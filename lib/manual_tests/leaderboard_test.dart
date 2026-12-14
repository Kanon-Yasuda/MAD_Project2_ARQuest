import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';

import '../models/user_model.dart';
import '../models/leaderboard_model.dart';

import '../services/firestore_service.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';
import '../services/leaderboard_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const LeaderboardTestApp());
}

class LeaderboardTestApp extends StatefulWidget {
  const LeaderboardTestApp({super.key});

  @override
  State<LeaderboardTestApp> createState() => _LeaderboardTestAppState();
}

class _LeaderboardTestAppState extends State<LeaderboardTestApp> {
  final auth = FirebaseAuth.instance;
  final firestoreService = FirestoreService();
  final huntService = HuntService();
  final progressService = ProgressService();
  final leaderboardService = LeaderboardService();

  int passed = 0;
  static const totalTests = 14;

  String result = 'Running leaderboard tests...';

  @override
  void initState() {
    super.initState();
    runTests();
  }

  // Check test results
  void check(bool condition, String message) {
    if (!condition) {
      throw Exception(message);
    }

    passed++;
    debugPrint('PASS $passed: $message');
  }

  // Create a local test account and profile
  Future<String> createTestUser({
    required String email,
    required String username,
    required bool showOnLeaderboard,
  }) async {
    await auth.signOut();

    final credential = await auth.createUserWithEmailAndPassword(
      email: email,
      password: 'LocalTest123!',
    );

    final user = credential.user!;

    await user.getIdToken(true);

    await firestoreService.createUser(
      UserModel(
        userId: user.uid,
        username: username,
        email: email,
        preferences: {'showOnLeaderboard': showOnLeaderboard},
      ),
    );

    return user.uid;
  }

  // Sign in to an existing local account
  Future<void> signIn(String email) async {
    await auth.signOut();

    final credential = await auth.signInWithEmailAndPassword(
      email: email,
      password: 'LocalTest123!',
    );

    await credential.user!.getIdToken(true);
  }

  // Read the latest leaderboard document
  Future<LeaderboardModel?> readLeaderboard(String userId) async {
    final doc = await FirebaseFirestore.instance
        .collection('leaderboard')
        .doc(userId)
        .get(const GetOptions(source: Source.server));

    if (!doc.exists) {
      return null;
    }

    return LeaderboardModel.fromMap(doc.data()!);
  }

  // Wait for asynchronous Firestore triggers
  Future<void> waitForLeaderboard(
    String userId,
    bool Function(LeaderboardModel?) condition,
  ) async {
    for (int i = 0; i < 40; i++) {
      final player = await readLeaderboard(userId);

      if (condition(player)) {
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));
    }

    throw Exception('Leaderboard synchronization timed out');
  }

  Future<void> runTests() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final creatorEmail = 'creator.$timestamp@example.com';

      final playerEmail = 'player.$timestamp@example.com';

      // Create User A
      final creatorId = await createTestUser(
        email: creatorEmail,
        username: 'TestCreator',
        showOnLeaderboard: false,
      );

      // Create a hunt
      final huntId = await huntService.createHunt(
        title: 'Leaderboard Test Hunt',
        description: 'Test leaderboard scoring',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      final clue1 = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the first treasure',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
        points: 100,
      );

      final clue2 = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the second treasure',
        order: 2,
        latitude: 33.7535,
        longitude: -84.3852,
        points: 100,
      );

      final clue3 = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the final treasure',
        order: 3,
        latitude: 33.7538,
        longitude: -84.3853,
        points: 100,
      );

      await huntService.publishHunt(huntId);

      final publishedHunt = await huntService.getHunt(huntId);

      // Test 1: Server publishing
      check(
        publishedHunt != null &&
            publishedHunt.isPublished &&
            publishedHunt.ownerId == creatorId,
        'Hunt created and published by server',
      );

      // Create User B
      final playerId = await createTestUser(
        email: playerEmail,
        username: 'TestPlayer',
        showOnLeaderboard: true,
      );

      await waitForLeaderboard(
        playerId,
        (player) => player != null && player.totalPoints == 0,
      );

      // Test 2: Start another user's hunt
      await progressService.startHunt(huntId);

      final initialProgress = await progressService.getProgress(huntId);

      check(
        creatorId != playerId &&
            initialProgress != null &&
            initialProgress.score == 0 &&
            initialProgress.userId == playerId,
        'Player started another user hunt',
      );

      // Complete the first clue
      final firstResult = await progressService.completeClue(
        huntId: huntId,
        clueId: clue1,
        latitude: 33.7531,
        longitude: -84.3851,
      );

      final firstProfile = await firestoreService.getUser(playerId);

      // Test 3: Total points
      check(
        firstResult['pointsEarned'] == 100 &&
            firstResult['rankingPointsEarned'] == 100 &&
            firstProfile?.totalPoints == 100,
        'User total points increased to 100',
      );

      // Test 4: Leaderboard points
      final firstLeaderboard = await leaderboardService.getMyLeaderboard();

      check(
        firstLeaderboard?.totalPoints == 100 &&
            firstLeaderboard?.username == 'TestPlayer',
        'Leaderboard points synchronized',
      );

      // Test 5: Duplicate clue
      final duplicate = await progressService.completeClue(
        huntId: huntId,
        clueId: clue1,
        latitude: 33.7531,
        longitude: -84.3851,
      );

      final duplicateProfile = await firestoreService.getUser(playerId);

      final duplicateLeaderboard = await readLeaderboard(playerId);

      check(
        duplicate['alreadyCompleted'] == true &&
            duplicate['rankingPointsEarned'] == 0 &&
            duplicateProfile?.totalPoints == 100 &&
            duplicateLeaderboard?.totalPoints == 100,
        'Duplicate clue did not increase total points',
      );

      // Test 6: Concurrent requests
      final concurrentResults = await Future.wait([
        progressService.completeClue(
          huntId: huntId,
          clueId: clue2,
          latitude: 33.7535,
          longitude: -84.3852,
        ),
        progressService.completeClue(
          huntId: huntId,
          clueId: clue2,
          latitude: 33.7535,
          longitude: -84.3852,
        ),
      ]);

      final awardedPoints = concurrentResults.fold<int>(
        0,
        (total, item) => total + (item['rankingPointsEarned'] as num).toInt(),
      );

      final concurrentProfile = await firestoreService.getUser(playerId);

      final concurrentLeaderboard = await readLeaderboard(playerId);

      check(
        awardedPoints == 100 &&
            concurrentProfile?.totalPoints == 200 &&
            concurrentLeaderboard?.totalPoints == 200,
        'Concurrent requests awarded points once',
      );

      // Subscribe before completing the final clue
      final liveUpdate = leaderboardService
          .getLeaderboardStream()
          .firstWhere(
            (players) => players.any(
              (player) =>
                  player.userId == playerId && player.totalPoints == 300,
            ),
          )
          .timeout(const Duration(seconds: 30));

      // Complete the final clue
      final finalResult = await progressService.completeClue(
        huntId: huntId,
        clueId: clue3,
        latitude: 33.7538,
        longitude: -84.3853,
      );

      final finalProfile = await firestoreService.getUser(playerId);

      final finalProgress = await progressService.getProgress(huntId);

      final finalLeaderboard = await readLeaderboard(playerId);

      // Test 7: Completed hunt statistics
      check(
        finalResult['completed'] == true &&
            finalProgress?.completed == true &&
            finalProgress?.score == 300 &&
            finalProfile?.totalPoints == 300 &&
            finalProfile?.completedHunts == 1 &&
            finalLeaderboard?.totalPoints == 300 &&
            finalLeaderboard?.completedHunts == 1,
        'Hunt completed with 300 points and one completion',
      );

      // Test 8: Play own hunt
      await signIn(creatorEmail);

      await progressService.startHunt(huntId);

      final ownResult1 = await progressService.completeClue(
        huntId: huntId,
        clueId: clue1,
        latitude: 33.7531,
        longitude: -84.3851,
      );

      final ownResult2 = await progressService.completeClue(
        huntId: huntId,
        clueId: clue2,
        latitude: 33.7535,
        longitude: -84.3852,
      );

      final ownResult3 = await progressService.completeClue(
        huntId: huntId,
        clueId: clue3,
        latitude: 33.7538,
        longitude: -84.3853,
      );

      final creatorProfile = await firestoreService.getUser(creatorId);

      final creatorProgress = await progressService.getProgress(huntId);

      final creatorLeaderboard = await readLeaderboard(creatorId);

      check(
        ownResult1['rankingPointsEarned'] == 0 &&
            ownResult2['rankingPointsEarned'] == 0 &&
            ownResult3['rankingPointsEarned'] == 0 &&
            creatorProgress?.score == 300 &&
            creatorProgress?.completed == true &&
            creatorProfile?.totalPoints == 0 &&
            creatorProfile?.completedHunts == 0 &&
            creatorLeaderboard == null,
        'Own hunt excluded from ranking points',
      );

      await signIn(playerEmail);

      // Test 9: Real-time leaderboard
      final livePlayers = await liveUpdate;

      final players = await leaderboardService.getLeaderboard();

      final rank = await leaderboardService.getMyRank();

      final higherPlayers = await FirebaseFirestore.instance
          .collection('leaderboard')
          .where('totalPoints', isGreaterThan: 300)
          .count()
          .get();

      check(
        livePlayers.any(
              (player) =>
                  player.userId == playerId && player.totalPoints == 300,
            ) &&
            players.any((player) => player.userId == playerId) &&
            rank == (higherPlayers.count ?? 0) + 1,
        'Real-time leaderboard and player rank verified',
      );

      // Test 10: Tie ranking
      final tiedPlayers = [
        LeaderboardModel(
          userId: 'tie1',
          username: 'Player 1',
          totalPoints: 300,
        ),
        LeaderboardModel(
          userId: 'tie2',
          username: 'Player 2',
          totalPoints: 300,
        ),
        LeaderboardModel(
          userId: 'tie3',
          username: 'Player 3',
          totalPoints: 100,
        ),
      ];

      final ranks = leaderboardService.calculateRanks(tiedPlayers);

      check(
        ranks.length == 3 && ranks[0] == 1 && ranks[1] == 1 && ranks[2] == 3,
        'Tie ranking calculated as 1, 1, 3',
      );

      // Test 11: Username synchronization
      await firestoreService.updateUsername(playerId, 'UpdatedPlayer');

      await waitForLeaderboard(
        playerId,
        (player) => player?.username == 'UpdatedPlayer',
      );

      final updatedPlayer = await readLeaderboard(playerId);

      check(
        updatedPlayer?.username == 'UpdatedPlayer' &&
            updatedPlayer?.totalPoints == 300,
        'Username synchronized without changing points',
      );

      // Test 12: Disable leaderboard visibility
      await firestoreService.updateLeaderboardPreference(playerId, false);

      await waitForLeaderboard(playerId, (player) => player == null);

      final hiddenPlayer = await leaderboardService.getMyLeaderboard();

      final hiddenRank = await leaderboardService.getMyRank();

      check(
        hiddenPlayer == null && hiddenRank == null,
        'Private user removed from leaderboard',
      );

      // Test 13: Preserve private statistics
      final privateProfile = await firestoreService.getUser(playerId);

      check(
        privateProfile?.showOnLeaderboard == false &&
            privateProfile?.totalPoints == 300 &&
            privateProfile?.completedHunts == 1,
        'Private user statistics preserved',
      );

      // Test 14: Enable leaderboard visibility again
      await firestoreService.updateLeaderboardPreference(playerId, true);

      await waitForLeaderboard(
        playerId,
        (player) =>
            player?.totalPoints == 300 &&
            player?.completedHunts == 1 &&
            player?.username == 'UpdatedPlayer',
      );

      final restoredPlayer = await readLeaderboard(playerId);

      check(
        restoredPlayer?.totalPoints == 300 &&
            restoredPlayer?.completedHunts == 1 &&
            restoredPlayer?.username == 'UpdatedPlayer',
        'Leaderboard restored with existing statistics',
      );

      debugPrint('Creator ID: $creatorId');
      debugPrint('Player ID: $playerId');
      debugPrint('Hunt ID: $huntId');
      debugPrint('Player rank: $rank');
      debugPrint('Leaderboard tests: $passed/$totalTests passed');

      if (!mounted) return;

      setState(() {
        result =
            'Leaderboard tests: $passed/$totalTests passed\n\n'
            'Player Score: 300\n'
            'Completed Hunts: 1\n'
            'Creator Ranking Points: 0\n'
            'Privacy Sync: PASS';
      });
    } catch (error, stackTrace) {
      debugPrint('FAIL: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        result =
            'Leaderboard tests: $passed/$totalTests passed\n\n'
            'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Leaderboard Test')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              result,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
      ),
    );
  }
}
