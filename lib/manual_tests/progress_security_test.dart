import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const ProgressSecurityTestApp());
}

class ProgressSecurityTestApp extends StatefulWidget {
  const ProgressSecurityTestApp({super.key});

  @override
  State<ProgressSecurityTestApp> createState() =>
      _ProgressSecurityTestAppState();
}

class _ProgressSecurityTestAppState extends State<ProgressSecurityTestApp> {
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;

  final functions = FirebaseFunctions.instanceFor(region: 'us-central1');

  final huntService = HuntService();
  final progressService = ProgressService();

  int passed = 0;

  String result = 'Running progress security tests...';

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

    throw Exception('Security failure: $message');
  }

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

    throw Exception('Security failure: $message');
  }

  Future<void> runTests() async {
    try {
      await auth.signOut();

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      // Create first local test account
      final firstUser = await auth.createUserWithEmailAndPassword(
        email: 'security.a.$timestamp@example.com',
        password: 'LocalTest123!',
      );

      final userId = firstUser.user!.uid;

      // Create a published test hunt
      final huntId = await huntService.createHunt(
        title: 'Progress Security Hunt',
        description: 'Test progress security',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      final clueId = await huntService.addClue(
        huntId: huntId,
        hint: 'Find the treasure',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
        points: 100,
      );

      await huntService.publishHunt(huntId);
      await progressService.startHunt(huntId);

      final progressRef = db.collection('progress').doc('${userId}_$huntId');

      // Test 1: Read own progress
      final ownProgress = await progressRef.get(
        const GetOptions(source: Source.server),
      );

      check(
        ownProgress.exists && ownProgress.data()?['userId'] == userId,
        'Own progress read allowed',
      );

      // Create another valid published hunt
      final secondHuntId = await huntService.createHunt(
        title: 'Second Security Hunt',
        description: 'Test direct progress creation',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      await huntService.addClue(
        huntId: secondHuntId,
        hint: 'Find another treasure',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
      );

      await huntService.publishHunt(secondHuntId);

      // Test 2: Block direct progress creation
      await expectDenied('Direct progress creation blocked', () async {
        await db.collection('progress').doc('${userId}_$secondHuntId').set({
          'userId': userId,
          'huntId': secondHuntId,
          'completedClues': [],
          'score': 0,
          'completed': false,
          'startedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'completedAt': null,
        });
      });

      // Test 3: Block score manipulation
      await expectDenied('Score manipulation blocked', () async {
        await progressRef.update({'score': 99999});
      });

      // Test 4: Block clue manipulation
      await expectDenied('Completed clue manipulation blocked', () async {
        await progressRef.update({
          'completedClues': [clueId],
        });
      });

      // Test 5: Block completion manipulation
      await expectDenied('Game completion manipulation blocked', () async {
        await progressRef.update({
          'completed': true,
          'completedAt': FieldValue.serverTimestamp(),
        });
      });

      // Test 6: Block progress deletion
      await expectDenied('Progress deletion blocked', () async {
        await progressRef.delete();
      });

      // Create an unpublished hunt
      final draftHuntId = await huntService.createHunt(
        title: 'Private Draft Hunt',
        description: 'This hunt is not published',
        difficulty: 'easy',
        gameMode: 'map',
        boundary: {
          'latitude': 33.7530,
          'longitude': -84.3850,
          'radiusMeters': 500,
        },
      );

      // Test 7: Block unpublished hunt
      await expectFunctionError(
        'Unpublished hunt start blocked',
        'failed-precondition',
        () async {
          await progressService.startHunt(draftHuntId);
        },
      );

      // Test 8: Block nonexistent hunt
      await expectFunctionError(
        'Nonexistent hunt start blocked',
        'not-found',
        () async {
          await progressService.startHunt('missing_hunt_$timestamp');
        },
      );

      // Test 9: Block invalid hunt ID
      await expectFunctionError(
        'Invalid hunt ID blocked',
        'invalid-argument',
        () async {
          await progressService.startHunt('');
        },
      );

      // Create second local test account
      await auth.signOut();

      final secondUser = await auth.createUserWithEmailAndPassword(
        email: 'security.b.$timestamp@example.com',
        password: 'LocalTest123!',
      );

      if (secondUser.user!.uid == userId) {
        throw Exception('Second account is invalid');
      }

      await secondUser.user!.getIdToken(true);

      // Test 10: Block another user's progress read
      await expectDenied('Other user progress read blocked', () async {
        await progressRef.get(const GetOptions(source: Source.server));
      });

      // Test 11: Block another user's progress update
      await expectDenied('Other user progress update blocked', () async {
        await progressRef.update({'score': 500});
      });

      await auth.signOut();

      // Test 12: Call function without authentication
      await expectFunctionError(
        'Unauthenticated hunt start blocked',
        'unauthenticated',
        () async {
          await functions.httpsCallable('startHunt').call({'huntId': huntId});
        },
      );

      // Test 13: Read without authentication
      await expectDenied('Unauthenticated progress read blocked', () async {
        await progressRef.get(const GetOptions(source: Source.server));
      });

      debugPrint('Progress security tests: $passed/13 passed');

      if (!mounted) return;

      setState(() {
        result = 'Progress security tests: $passed/13 passed';
      });
    } catch (error, stackTrace) {
      debugPrint('FAIL: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        result =
            'Progress security tests: $passed/13 passed\n\n'
            'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Progress Security Test')),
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
