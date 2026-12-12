import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';

import '../ai/generated_quest.dart';
import '../ai/sample_locations.dart';
import '../services/ai_quest_service.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const MaterialApp(home: AiIntegrationTest()));
}

class AiIntegrationTest extends StatefulWidget {
  const AiIntegrationTest({super.key});

  @override
  State<AiIntegrationTest> createState() => _AiIntegrationTestState();
}

class _AiIntegrationTestState extends State<AiIntegrationTest> {
  final List<String> _logs = [];

  int _passed = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    runTests();
  }

  void log(String message) {
    debugPrint(message);

    if (mounted) {
      setState(() {
        _logs.add(message);
      });
    }
  }

  void check(String name, bool condition) {
    _total++;

    if (condition) {
      _passed++;
      log('PASS: $name');
    } else {
      log('FAIL: $name');
    }
  }

  Future<void> runTests() async {
    try {
      final auth = FirebaseAuth.instance;
      final aiService = AiQuestService();
      final huntService = HuntService();
      final progressService = ProgressService();

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      await auth.signOut();

      await auth.createUserWithEmailAndPassword(
        email: 'ai.$timestamp@example.com',
        password: 'LocalTest123!',
      );

      check('T1 - Emulator authentication', auth.currentUser != null);

      // Generate an AI quest.
      final quest = aiService.generateQuest(
        locations: SampleLocations.locations,
        difficulty: 'easy',
        gameMode: 'map',
        centerLatitude: SampleLocations.centerLatitude,
        centerLongitude: SampleLocations.centerLongitude,
        radiusMeters: SampleLocations.radiusMeters,
        seed: 42,
      );

      check('T2 - AI quest generated', quest.clueCount == 3);

      check('T3 - Generated quest points', quest.totalPoints == 150);

      check(
        'T4 - Allowed locations only',
        quest.locationIds.every((id) => id.startsWith('L')),
      );

      // Save the generated quest.
      final huntId = await aiService.saveQuest(
        quest: quest,
        locations: SampleLocations.locations,
      );

      check('T5 - Quest saved to Firestore', huntId.isNotEmpty);

      log('Hunt ID: $huntId');

      final hunt = await huntService.getHunt(huntId);

      check(
        'T6 - Hunt data matches generated quest',
        hunt != null &&
            hunt.title == quest.title &&
            hunt.description == quest.description &&
            hunt.difficulty == quest.difficulty &&
            hunt.gameMode == quest.gameMode,
      );

      check('T7 - Quest saved as draft', hunt != null && !hunt.isPublished);

      check('T8 - Correct hunt owner', hunt?.ownerId == auth.currentUser?.uid);

      final clues = await huntService.getClues(huntId);

      check('T9 - All generated clues saved', clues.length == quest.clueCount);

      bool cluesMatch = clues.length == quest.clueCount;

      if (cluesMatch) {
        for (int i = 0; i < clues.length; i++) {
          final saved = clues[i];
          final generated = quest.clues[i];

          if (saved.order != generated.order ||
              saved.hint != generated.hint ||
              saved.latitude != generated.latitude ||
              saved.longitude != generated.longitude ||
              saved.points != generated.points ||
              saved.radiusMeters != generated.radiusMeters) {
            cluesMatch = false;
          }
        }
      }

      check('T10 - Saved clue data matches AI output', cluesMatch);

      // Publish through Cloud Functions.
      await aiService.publishQuest(huntId);

      final published = await huntService.getHunt(huntId);

      check('T11 - AI quest published', published?.isPublished == true);

      // Start the generated hunt.
      await progressService.startHunt(huntId);

      final initial = await progressService.getProgress(huntId);

      check(
        'T12 - Game progress initialized',
        initial != null &&
            initial.score == 0 &&
            initial.completedClues.isEmpty &&
            !initial.completed,
      );

      // Simulate discovery using test coordinates.
      for (final clue in clues) {
        await progressService.completeClue(
          huntId: huntId,
          clueId: clue.clueId,
          latitude: clue.latitude,
          longitude: clue.longitude,
        );
      }

      final completed = await progressService.getProgress(huntId);

      check(
        'T13 - All AI clues completed',
        completed?.completedClues.length == quest.clueCount,
      );

      check('T14 - Correct final score', completed?.score == quest.totalPoints);

      check(
        'T15 - AI hunt completed successfully',
        completed?.completed == true,
      );

      // Repeat the last clue.
      await progressService.completeClue(
        huntId: huntId,
        clueId: clues.last.clueId,
        latitude: clues.last.latitude,
        longitude: clues.last.longitude,
      );

      final repeated = await progressService.getProgress(huntId);

      check(
        'T16 - Duplicate clue gives no extra points',
        repeated?.score == quest.totalPoints,
      );

      // Create an invalid quest.
      final invalidQuest = GeneratedQuest(
        title: quest.title,
        description: quest.description,
        difficulty: quest.difficulty,
        gameMode: quest.gameMode,
        boundary: quest.boundary,
        clues: quest.clues,
        locationIds: ['X01', ...quest.locationIds.skip(1)],
        generationMethod: quest.generationMethod,
        seed: quest.seed,
      );

      bool invalidRejected = false;

      try {
        await aiService.saveQuest(
          quest: invalidQuest,
          locations: SampleLocations.locations,
        );
      } on StateError {
        invalidRejected = true;
      }

      check('T17 - Invalid AI quest rejected before saving', invalidRejected);

      // Verify authentication is required.
      await auth.signOut();

      bool signedOutRejected = false;

      try {
        await aiService.saveQuest(
          quest: quest,
          locations: SampleLocations.locations,
        );
      } catch (_) {
        signedOutRejected = true;
      }

      check('T18 - Signed-out user cannot save quest', signedOutRejected);

      log('================================');
      log('RESULT: $_passed / $_total tests passed');
      log('================================');
    } catch (error, stackTrace) {
      log('TEST ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      log('RESULT: $_passed / $_total checks passed before error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Integration Test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: _logs
            .map(
              (message) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  message,
                  style: TextStyle(
                    color: message.startsWith('PASS')
                        ? Colors.green
                        : message.startsWith('FAIL') ||
                              message.startsWith('TEST ERROR')
                        ? Colors.red
                        : null,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
