import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../services/analytics_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const AnalyticsTestApp());
}

class AnalyticsTestApp extends StatelessWidget {
  const AnalyticsTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AnalyticsTestPage(),
    );
  }
}

class AnalyticsTestPage extends StatefulWidget {
  const AnalyticsTestPage({super.key});

  @override
  State<AnalyticsTestPage> createState() => _AnalyticsTestPageState();
}

class _AnalyticsTestPageState extends State<AnalyticsTestPage> {
  final AnalyticsService _analytics = AnalyticsService();

  final List<String> _logs = [];

  bool _isRunning = false;

  int _eventCount = 0;

  void addLog(String message) {
    if (!mounted) return;

    setState(() {
      _logs.insert(0, message);
    });

    debugPrint(message);
  }

  Future<void> testEvent(String name, Future<void> Function() action) async {
    try {
      await action();

      if (!mounted) return;

      setState(() {
        _eventCount++;
      });

      addLog('CALLED: $name');
    } catch (error) {
      addLog('FAIL: $name - $error');
    }

    await Future.delayed(const Duration(seconds: 2));
  }

  Future<void> runAllTests() async {
    setState(() {
      _isRunning = true;
      _eventCount = 0;
      _logs.clear();
    });

    addLog('Starting Analytics tests...');

    await testEvent('sign_up', () => _analytics.logSignUp('email'));

    await testEvent('login', () => _analytics.logLogin('email'));

    await testEvent(
      'game_mode_selected',
      () => _analytics.logGameModeSelected('map'),
    );

    await testEvent(
      'ai_quest_generated',
      () => _analytics.logAiQuestGenerated(
        difficulty: 'easy',
        gameMode: 'map',
        clueCount: 3,
      ),
    );

    await testEvent(
      'hunt_created',
      () => _analytics.logHuntCreated(difficulty: 'easy', gameMode: 'map'),
    );

    await testEvent('hunt_published', () => _analytics.logHuntPublished());

    await testEvent('hunt_started', () => _analytics.logHuntStarted());

    await testEvent(
      'clue_completed',
      () => _analytics.logClueCompleted(points: 50),
    );

    await testEvent(
      'hunt_completed',
      () => _analytics.logHuntCompleted(score: 150),
    );

    await testEvent('ar_photo_saved', () => _analytics.logArPhotoSaved());

    await testEvent(
      'leaderboard_viewed',
      () => _analytics.logLeaderboardViewed(),
    );

    addLog('Finished: $_eventCount / 11 event calls.');

    addLog('Verify all events in Firebase DebugView.');

    if (!mounted) return;

    setState(() {
      _isRunning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics Test')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Firebase Analytics',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            Text(
              'Event calls: $_eventCount / 11',
              style: const TextStyle(fontSize: 20),
            ),

            const SizedBox(height: 12),

            LinearProgressIndicator(value: _eventCount / 11),

            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: _isRunning ? null : runAllTests,
              child: Text(
                _isRunning ? 'Running Tests...' : 'Run All Analytics Tests',
              ),
            ),

            const SizedBox(height: 16),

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
