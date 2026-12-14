import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const ProgressTestApp());
}

class ProgressTestApp extends StatefulWidget {
  const ProgressTestApp({super.key});

  @override
  State<ProgressTestApp> createState() => _ProgressTestAppState();
}

class _ProgressTestAppState extends State<ProgressTestApp> {
  String result = 'Running progress tests...';

  int passed = 0;

  final auth = FirebaseAuth.instance;
  final huntService = HuntService();
  final progressService = ProgressService();

  @override
  void initState() {
    super.initState();
    runTests();
  }

  void check(bool condition, String message) {
    if (!condition) {
      throw Exception(message);
    }

    passed++;
    debugPrint('PASS $passed: $message');
  }

  Future<void> runTests() async {
    try {
      // Test 1: Create a local test account
      await auth.signOut();

      final email =
          'progress.${DateTime.now().millisecondsSinceEpoch}'
          '@example.com';

      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: 'LocalTest123!',
      );

      check(
        credential.user != null,
        'Emulator connection and account creation',
      );

      // Test 2: Create and publish a hunt
      final huntId = await huntService.createHunt(
        title: 'Progress Test Hunt',
        description: 'Test game progress and scoring',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      await huntService.addClue(
        huntId: huntId,
        hint: 'Find the first treasure',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
        points: 100,
      );

      await huntService.addClue(
        huntId: huntId,
        hint: 'Find the second treasure',
        order: 2,
        latitude: 33.7535,
        longitude: -84.3852,
        points: 100,
      );

      await huntService.publishHunt(huntId);

      final hunt = await huntService.getHunt(huntId);

      check(
        hunt != null && hunt.isPublished,
        'Test hunt created and published',
      );

      // Test 3: Start hunt through Cloud Functions
      await progressService.startHunt(huntId);

      check(true, 'Cloud Functions startHunt completed');

      // Test 4: Read progress
      final progress = await progressService.getProgress(huntId);

      check(
        progress != null &&
            progress.userId == credential.user!.uid &&
            progress.huntId == huntId,
        'Progress document retrieved',
      );

      // Test 5: Verify initial score
      check(progress!.score == 0, 'Initial score is zero');

      // Test 6: Verify initial game status
      check(
        !progress.completed &&
            progress.completedClues.isEmpty &&
            progress.completedAt == null,
        'Initial game status is correct',
      );

      // Test 7: Start the same hunt again
      final originalStartedAt = progress.startedAt;
      final originalUpdatedAt = progress.updatedAt;

      await progressService.startHunt(huntId);

      final existingProgress = await progressService.getProgress(huntId);

      check(
        existingProgress != null &&
            existingProgress.startedAt == originalStartedAt &&
            existingProgress.updatedAt == originalUpdatedAt &&
            existingProgress.score == progress.score,
        'Duplicate start preserves existing progress',
      );

      // Test 8: Read all user progress
      final progressList = await progressService.getMyProgress();

      check(
        progressList.length == 1 && progressList.first.huntId == huntId,
        'User progress list retrieved',
      );

      debugPrint('Hunt ID: $huntId');
      debugPrint('User ID: ${credential.user!.uid}');
      debugPrint('Progress tests: $passed/8 passed');

      if (!mounted) return;

      setState(() {
        result = 'Progress tests: $passed/8 passed';
      });
    } catch (error, stackTrace) {
      debugPrint('FAIL: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        result =
            'Progress tests: $passed/8 passed\n\n'
            'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Progress Test')),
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
