import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';
import '../ai/sample_locations.dart';
import '../services/auth_service.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';
import '../services/ai_quest_service.dart';
import '../services/photo_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(const AnalyticsIntegrationApp());
}

class AnalyticsIntegrationApp extends StatelessWidget {
  const AnalyticsIntegrationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AnalyticsIntegrationPage(),
    );
  }
}

class AnalyticsIntegrationPage extends StatefulWidget {
  const AnalyticsIntegrationPage({super.key});

  @override
  State<AnalyticsIntegrationPage> createState() =>
      _AnalyticsIntegrationPageState();
}

class _AnalyticsIntegrationPageState extends State<AnalyticsIntegrationPage> {
  final AuthService _auth = AuthService();
  final HuntService _hunts = HuntService();
  final ProgressService _progress = ProgressService();
  final AiQuestService _ai = AiQuestService();
  final PhotoService _photos = PhotoService();

  final List<String> _logs = [];

  bool _running = false;

  int _passed = 0;
  int _failed = 0;

  void addLog(String message) {
    debugPrint(message);

    if (!mounted) return;

    setState(() {
      _logs.insert(0, message);
    });
  }

  void check(String name, bool condition) {
    if (condition) {
      _passed++;
      addLog('PASS: $name');
    } else {
      _failed++;
      addLog('FAIL: $name');
    }
  }

  Future<void> expectFailure(
    String name,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      check(name, false);
    } catch (_) {
      check(name, true);
    }
  }

  Future<void> runTests() async {
    setState(() {
      _running = true;
      _passed = 0;
      _failed = 0;
      _logs.clear();
    });

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final email = 'analytics.$timestamp@example.com';

      const password = 'LocalTest123!';

      // T1: Sign up
      await _auth.signOut();

      final account = await _auth.signUp(email, password);

      check('T1. Sign up', account.user != null);

      // T2: Sign in
      await _auth.signOut();

      final login = await _auth.signIn(email, password);

      check('T2. Sign in', login.user != null);

      // T3: Failed login
      await _auth.signOut();

      await expectFailure('T3. Invalid login rejected', () async {
        await _auth.signIn(email, 'WrongPassword123!');
      });

      await _auth.signIn(email, password);

      // T4: Generate AI quest
      final quest = _ai.generateQuest(
        locations: SampleLocations.locations,
        difficulty: 'easy',
        gameMode: 'map',
        centerLatitude: SampleLocations.centerLatitude,
        centerLongitude: SampleLocations.centerLongitude,
        radiusMeters: SampleLocations.radiusMeters,
        seed: 42,
      );

      check('T4. AI quest generated', quest.clues.length == 3);

      // T5: Save hunt
      final huntId = await _ai.saveQuest(
        quest: quest,
        locations: SampleLocations.locations,
      );

      final hunt = await _hunts.getHunt(huntId);

      check('T5. Hunt created', hunt != null && !hunt.isPublished);

      // T6: Publish hunt
      await _hunts.publishHunt(huntId);

      final published = await _hunts.getHunt(huntId);

      check('T6. Hunt published', published?.isPublished == true);

      // T7: Duplicate publication
      await _hunts.publishHunt(huntId);

      check(
        'T7. Duplicate publication is safe',
        (await _hunts.getHunt(huntId))?.isPublished == true,
      );

      // T8: Start hunt
      await _progress.startHunt(huntId);

      final initial = await _progress.getProgress(huntId);

      check(
        'T8. Hunt started',
        initial != null && initial.score == 0 && !initial.completed,
      );

      // T9: Duplicate start
      await _progress.startHunt(huntId);

      final restarted = await _progress.getProgress(huntId);

      check(
        'T9. Duplicate start preserves progress',
        initial != null &&
            restarted != null &&
            initial.startedAt == restarted.startedAt,
      );

      final clues = await _hunts.getClues(huntId);

      if (clues.length != 3) {
        throw StateError('Expected three clues.');
      }

      // T10: Invalid location
      await expectFailure('T10. Distant clue rejected', () async {
        await _progress.completeClue(
          huntId: huntId,
          clueId: clues.first.clueId,
          latitude: 0,
          longitude: 0,
        );
      });

      // T11: First clue
      final first = await _progress.completeClue(
        huntId: huntId,
        clueId: clues[0].clueId,
        latitude: clues[0].latitude,
        longitude: clues[0].longitude,
      );

      check(
        'T11. First clue completed',
        first['pointsEarned'] == 50 && first['alreadyCompleted'] == false,
      );

      // T12: Duplicate clue
      final duplicate = await _progress.completeClue(
        huntId: huntId,
        clueId: clues[0].clueId,
        latitude: clues[0].latitude,
        longitude: clues[0].longitude,
      );

      check(
        'T12. Duplicate clue awards zero points',
        duplicate['alreadyCompleted'] == true && duplicate['pointsEarned'] == 0,
      );

      // T13: Second clue
      final second = await _progress.completeClue(
        huntId: huntId,
        clueId: clues[1].clueId,
        latitude: clues[1].latitude,
        longitude: clues[1].longitude,
      );

      check('T13. Second clue completed', second['score'] == 100);

      // T14: Final clue
      final last = await _progress.completeClue(
        huntId: huntId,
        clueId: clues[2].clueId,
        latitude: clues[2].latitude,
        longitude: clues[2].longitude,
      );

      check(
        'T14. Hunt completed',
        last['completed'] == true && last['score'] == 150,
      );

      // T15: Duplicate final clue
      final repeatedLast = await _progress.completeClue(
        huntId: huntId,
        clueId: clues[2].clueId,
        latitude: clues[2].latitude,
        longitude: clues[2].longitude,
      );

      check(
        'T15. Duplicate final clue is safe',
        repeatedLast['alreadyCompleted'] == true &&
            repeatedLast['pointsEarned'] == 0 &&
            repeatedLast['score'] == 150,
      );

      // T16: Photo storage
      final Uint8List imageData = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAAB'
        'CAQAAAC1HAwCAAAAC0lEQVR42mP8/x8A'
        'AwMCAO+aZ1sAAAAASUVORK5CYII=',
      );

      final photo = await _photos.createPhoto(
        huntId: huntId,
        clueId: clues.last.clueId,
        imageData: imageData,
        contentType: 'image/png',
      );

      final savedPhoto = await _photos.getPhoto(photo.photoId);

      final downloaded = await _photos.getPhotoData(photo.photoId);

      check(
        'T16. Photo saved successfully',
        savedPhoto != null && downloaded.length == imageData.length,
      );

      // T17: Invalid photo
      await expectFailure('T17. Empty photo rejected', () async {
        await _photos.createPhoto(
          huntId: huntId,
          clueId: clues.last.clueId,
          imageData: Uint8List(0),
          contentType: 'image/png',
        );
      });

      await _auth.signOut();

      addLog('Verify event counts in DebugView.');
    } catch (error) {
      _failed++;
      addLog('ERROR: $error');
    } finally {
      addLog('RESULT: $_passed / 17 PASS');
      addLog('FAILED: $_failed');

      if (mounted) {
        setState(() {
          _running = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics Integration')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Backend Analytics Test',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'PASS: $_passed / 17',
              style: const TextStyle(fontSize: 22, color: Colors.green),
            ),
            Text('FAILED: $_failed', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: _passed / 17),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _running ? null : runTests,
              child: Text(
                _running ? 'Running Tests...' : 'Run Integration Tests',
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(_logs[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
