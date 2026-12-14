import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/hunt_service.dart';
import '../services/leaderboard_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const LeaderboardSecurityTestApp());
}

class LeaderboardSecurityTestApp extends StatefulWidget {
  const LeaderboardSecurityTestApp({super.key});

  @override
  State<LeaderboardSecurityTestApp> createState() =>
      _LeaderboardSecurityTestAppState();
}

class _LeaderboardSecurityTestAppState
    extends State<LeaderboardSecurityTestApp> {
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;

  final firestoreService = FirestoreService();
  final huntService = HuntService();
  final leaderboardService = LeaderboardService();

  int passed = 0;
  static const totalTests = 12;

  String result = 'Running leaderboard security tests...';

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

  // Check expected Firestore permission errors
  Future<void> expectDenied(
    String message,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        check(true, message);
        return;
      }

      rethrow;
    }

    throw Exception('Expected permission denial: $message');
  }

  // Check expected Cloud Functions errors
  Future<void> expectFunctionError(
    String message,
    String expectedCode,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on FirebaseFunctionsException catch (error) {
      if (error.code == expectedCode) {
        check(true, message);
        return;
      }

      rethrow;
    }

    throw Exception('Expected function rejection: $message');
  }

  // Create a local test user
  Future<String> createTestUser(
    String email,
    String username,
    bool showOnLeaderboard,
  ) async {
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

  // Wait for leaderboard trigger
  Future<void> waitForEntry(String userId) async {
    for (int i = 0; i < 40; i++) {
      final doc = await db
          .collection('leaderboard')
          .doc(userId)
          .get(const GetOptions(source: Source.server));

      if (doc.exists) {
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));
    }

    throw Exception('Leaderboard entry timed out');
  }

  Future<void> runTests() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final emailA = 'security.creator.$timestamp@example.com';

      final emailB = 'security.player.$timestamp@example.com';

      // Create User A
      final userA = await createTestUser(emailA, 'SecurityCreator', true);

      await waitForEntry(userA);

      final userRef = db.collection('users').doc(userA);

      final leaderboardRef = db.collection('leaderboard').doc(userA);

      // Test 1: Direct leaderboard creation
      await expectDenied('Direct leaderboard creation blocked', () async {
        await db.collection('leaderboard').doc('fake_$timestamp').set({
          'userId': 'fake_$timestamp',
          'username': 'FakePlayer',
          'totalPoints': 999999,
          'completedHunts': 999,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Test 2: Direct leaderboard update
      await expectDenied('Direct leaderboard score update blocked', () async {
        await leaderboardRef.update({'totalPoints': 999999});
      });

      // Test 3: Direct leaderboard deletion
      await expectDenied('Direct leaderboard deletion blocked', () async {
        await leaderboardRef.delete();
      });

      // Test 4: Modify private total points
      await expectDenied('User total points manipulation blocked', () async {
        await userRef.update({'totalPoints': 999999});
      });

      // Test 5: Modify completed hunts
      await expectDenied('Completed hunts manipulation blocked', () async {
        await userRef.update({'completedHunts': 999});
      });

      // Test 6: Unauthenticated leaderboard read
      await auth.signOut();

      await Future.delayed(const Duration(seconds: 2));

      await expectDenied('Unauthenticated leaderboard read blocked', () async {
        await leaderboardRef.get(const GetOptions(source: Source.server));
      });

      // Sign back in as User A
      final credential = await auth.signInWithEmailAndPassword(
        email: emailA,
        password: 'LocalTest123!',
      );

      await credential.user!.getIdToken(true);

      // Create an unpublished hunt
      final huntId = await huntService.createHunt(
        title: 'Leaderboard Security Hunt',
        description: 'Test server publishing security',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      final huntRef = db.collection('hunts').doc(huntId);

      // Test 7: Bypass server publishing
      await expectDenied('Direct hunt publishing blocked', () async {
        await huntRef.update({'isPublished': true});
      });

      // Test 8: Create a clue with excessive points
      await expectDenied('Clue with more than 100 points blocked', () async {
        await huntRef.collection('clues').doc('invalid_clue').set({
          'clueId': 'invalid_clue',
          'hint': 'Invalid points test',
          'order': 1,
          'latitude': 33.7531,
          'longitude': -84.3851,
          'points': 1000,
          'radiusMeters': 20.0,
        });
      });

      // Test 9: Publish a hunt without clues
      await expectFunctionError(
        'Publishing a hunt without clues blocked',
        'failed-precondition',
        () async {
          await huntService.publishHunt(huntId);
        },
      );

      // Add a valid clue
      await huntService.addClue(
        huntId: huntId,
        hint: 'Find the treasure',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
        points: 100,
      );

      // Create User B
      final userB = await createTestUser(emailB, 'SecurityPlayer', false);

      // Test 10: Publish another user's hunt
      await expectFunctionError(
        'Non-owner hunt publishing blocked',
        'permission-denied',
        () async {
          await huntService.publishHunt(huntId);
        },
      );

      // Test 11: Normal leaderboard access
      final players = await leaderboardService.getLeaderboard();

      final creatorEntry = await leaderboardRef.get(
        const GetOptions(source: Source.server),
      );

      check(
        userA != userB &&
            creatorEntry.exists &&
            creatorEntry.data()?['totalPoints'] == 0 &&
            players.length <= 50,
        'Authenticated leaderboard access allowed',
      );

      // Test 12: Normal privacy preference update
      await firestoreService.updateLeaderboardPreference(userB, true);

      await waitForEntry(userB);

      final profile = await firestoreService.getUser(userB);

      final playerEntry = await leaderboardService.getMyLeaderboard();

      check(
        profile?.showOnLeaderboard == true &&
            profile?.totalPoints == 0 &&
            playerEntry?.totalPoints == 0 &&
            playerEntry?.username == 'SecurityPlayer',
        'Valid privacy preference update allowed',
      );

      debugPrint('User A: $userA');
      debugPrint('User B: $userB');
      debugPrint('Hunt ID: $huntId');

      debugPrint(
        'Leaderboard security tests: '
        '$passed/$totalTests passed',
      );

      if (!mounted) return;

      setState(() {
        result =
            'Leaderboard security tests: '
            '$passed/$totalTests passed\n\n'
            'Score Manipulation: BLOCKED\n'
            'Unauthorized Publishing: BLOCKED\n'
            'Unauthorized Access: BLOCKED\n'
            'Valid User Access: PASS';
      });
    } catch (error, stackTrace) {
      debugPrint('FAIL: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        result =
            'Leaderboard security tests: '
            '$passed/$totalTests passed\n\n'
            'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Leaderboard Security Test')),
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
