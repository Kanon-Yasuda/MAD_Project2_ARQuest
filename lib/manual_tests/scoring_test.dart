import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const ScoringTestApp());
}

class ScoringTestApp extends StatefulWidget {
  const ScoringTestApp({super.key});

  @override
  State<ScoringTestApp> createState() => _ScoringTestAppState();
}

class _ScoringTestAppState extends State<ScoringTestApp> {
  final auth = FirebaseAuth.instance;
  final huntService = HuntService();
  final progressService = ProgressService();

  int passed = 0;
  String result = 'Running scoring tests...';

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

  // Check expected Cloud Functions errors
  Future<void> expectError(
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

    throw Exception('Expected rejection: $message');
  }

  Future<void> runTests() async {
    try {
      // Create a local test account
      await auth.signOut();

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      await auth.createUserWithEmailAndPassword(
        email: 'scoring.$timestamp@example.com',
        password: 'LocalTest123!',
      );

      // Create a test hunt
      final huntId = await huntService.createHunt(
        title: 'Scoring Test Hunt',
        description: 'Test clue discovery and scoring',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      // Create first clue
      final clue1 = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the first treasure',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
        points: 100,
      );

      // Create second clue
      final clue2 = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the second treasure',
        order: 2,
        latitude: 33.7535,
        longitude: -84.3852,
        points: 100,
      );

      // Create third clue
      final clue3 = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the final treasure',
        order: 3,
        latitude: 33.7538,
        longitude: -84.3853,
        points: 100,
      );

      await huntService.publishHunt(huntId);

      // Test 1: Start hunt
      await progressService.startHunt(huntId);

      final initialProgress = await progressService.getProgress(huntId);

      check(
        initialProgress != null &&
            initialProgress.score == 0 &&
            initialProgress.completedClues.isEmpty &&
            !initialProgress.completed,
        'Initial score is zero',
      );

      // Test 2: Reject invalid coordinates
      await expectError(
        'Invalid coordinates blocked',
        'invalid-argument',
        () async {
          await progressService.completeClue(
            huntId: huntId,
            clueId: clue1,
            latitude: 100.0,
            longitude: -84.3851,
          );
        },
      );

      // Test 3: Reject distant location
      await expectError(
        'Location outside discovery radius blocked',
        'failed-precondition',
        () async {
          await progressService.completeClue(
            huntId: huntId,
            clueId: clue1,
            latitude: 34.0000,
            longitude: -84.3851,
          );
        },
      );

      // Test 4: Reject incorrect clue order
      await expectError(
        'Incorrect clue order blocked',
        'failed-precondition',
        () async {
          await progressService.completeClue(
            huntId: huntId,
            clueId: clue2,
            latitude: 33.7535,
            longitude: -84.3852,
          );
        },
      );

      // Test 5: Complete first clue
      final firstResult = await progressService.completeClue(
        huntId: huntId,
        clueId: clue1,
        latitude: 33.7531,
        longitude: -84.3851,
      );

      final firstProgress = await progressService.getProgress(huntId);

      check(
        firstResult['success'] == true &&
            firstResult['pointsEarned'] == 100 &&
            firstResult['score'] == 100 &&
            firstProgress != null &&
            firstProgress.score == 100 &&
            firstProgress.completedClues.length == 1 &&
            firstProgress.completedClues.first == clue1,
        'First clue completed: 100 points',
      );

      // Test 6: Duplicate clue discovery
      final duplicateResult = await progressService.completeClue(
        huntId: huntId,
        clueId: clue1,
        latitude: 33.7531,
        longitude: -84.3851,
      );

      final duplicateProgress = await progressService.getProgress(huntId);

      check(
        duplicateResult['alreadyCompleted'] == true &&
            duplicateResult['pointsEarned'] == 0 &&
            duplicateResult['score'] == 100 &&
            duplicateProgress != null &&
            duplicateProgress.score == 100 &&
            duplicateProgress.completedClues.length == 1,
        'Duplicate clue did not award extra points',
      );

      // Test 7: Concurrent clue discovery requests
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

      final totalAwarded = concurrentResults.fold<int>(
        0,
        (total, item) => total + (item['pointsEarned'] as num).toInt(),
      );

      check(
        totalAwarded == 100 &&
            concurrentResults.every((item) => item['success'] == true) &&
            concurrentResults
                    .where((item) => item['alreadyCompleted'] == true)
                    .length ==
                1,
        'Concurrent requests awarded points only once',
      );

      // Test 8: Verify second clue score
      final secondProgress = await progressService.getProgress(huntId);

      check(
        secondProgress != null &&
            secondProgress.score == 200 &&
            secondProgress.completedClues.length == 2 &&
            secondProgress.completedClues[0] == clue1 &&
            secondProgress.completedClues[1] == clue2 &&
            !secondProgress.completed,
        'Second clue completed: 200 points',
      );

      // Test 9: Complete final clue
      final finalResult = await progressService.completeClue(
        huntId: huntId,
        clueId: clue3,
        latitude: 33.7538,
        longitude: -84.3853,
      );

      final finalProgress = await progressService.getProgress(huntId);

      check(
        finalResult['pointsEarned'] == 100 &&
            finalResult['score'] == 300 &&
            finalProgress != null &&
            finalProgress.score == 300,
        'Final clue completed: 300 points',
      );

      // Test 10: Verify automatic game completion
      check(
        finalResult['completed'] == true &&
            finalProgress!.completed &&
            finalProgress.completedClues.length == 3 &&
            finalProgress.completedClues[2] == clue3,
        'Game automatically completed',
      );

      // Test 11: Verify completion timestamp
      check(
        finalProgress!.completedAt != null &&
            !finalProgress.completedAt!.isBefore(finalProgress.startedAt),
        'Game completion timestamp saved',
      );

      // Test 12: Restart completed hunt
      await progressService.startHunt(huntId);

      final restartedProgress = await progressService.getProgress(huntId);

      check(
        restartedProgress != null &&
            restartedProgress.score == 300 &&
            restartedProgress.completed &&
            restartedProgress.completedClues.length == 3 &&
            restartedProgress.startedAt == finalProgress.startedAt &&
            restartedProgress.updatedAt == finalProgress.updatedAt &&
            restartedProgress.completedAt == finalProgress.completedAt,
        'Completed hunt restart preserved progress',
      );

      debugPrint('Hunt ID: $huntId');
      debugPrint('Final score: 300');
      debugPrint('Scoring tests: $passed/12 passed');

      if (!mounted) return;

      setState(() {
        result =
            'Scoring tests: $passed/12 passed\n\n'
            'Final Score: 300\n'
            'Game Completed: true';
      });
    } catch (error, stackTrace) {
      debugPrint('FAIL: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        result =
            'Scoring tests: $passed/12 passed\n\n'
            'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Scoring Test')),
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
