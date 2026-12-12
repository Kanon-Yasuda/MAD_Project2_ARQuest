import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../ai/sample_locations.dart';
import '../services/remote_config_service.dart';
import '../services/ai_quest_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MaterialApp(home: RemoteConfigTest()));
}

class RemoteConfigTest extends StatefulWidget {
  const RemoteConfigTest({super.key});

  @override
  State<RemoteConfigTest> createState() => _RemoteConfigTestState();
}

class _RemoteConfigTestState extends State<RemoteConfigTest> {
  final RemoteConfigService _config = RemoteConfigService();

  late final AiQuestService _aiService;

  StreamSubscription<Set<String>>? _subscription;

  final List<String> _logs = [];

  bool _ready = false;
  int _updateCount = 0;

  @override
  void initState() {
    super.initState();

    _aiService = AiQuestService(remoteConfig: _config);

    initializeConfig();
  }

  void log(String message) {
    debugPrint(message);

    if (mounted) {
      setState(() {
        _logs.insert(0, message);
      });
    }
  }

  Future<void> initializeConfig() async {
    try {
      await _config.initialize();

      if (!mounted) return;

      setState(() {
        _ready = true;
      });

      log('Remote Config initialized.');
      log('Fetch status: ${_config.lastFetchStatus}');
      log('Config: ${_config.getCurrentConfig()}');

      _subscription = _config.getConfigUpdates().listen(
        (keys) {
          if (!mounted) return;

          setState(() {
            _updateCount++;
          });

          log('LIVE UPDATE: $keys');
          log('Config: ${_config.getCurrentConfig()}');
        },
        onError: (Object error) {
          log('Listener error: $error');
        },
      );
    } catch (error) {
      log('Initialization error: $error');
    }
  }

  Future<void> refreshConfig() async {
    await _config.refresh();

    log('Manual refresh completed.');
    log('Fetch status: ${_config.lastFetchStatus}');
    log('Config: ${_config.getCurrentConfig()}');
  }

  void testAiGeneration(String gameMode) {
    final expected =
        _config.canGenerateAiQuest && _config.isGameModeEnabled(gameMode);

    try {
      final quest = _aiService.generateQuest(
        locations: SampleLocations.locations,
        difficulty: 'easy',
        gameMode: gameMode,
        centerLatitude: SampleLocations.centerLatitude,
        centerLongitude: SampleLocations.centerLongitude,
        radiusMeters: SampleLocations.radiusMeters,
        seed: 42,
      );

      if (expected) {
        log(
          'PASS: $gameMode AI generated '
          '${quest.clueCount} clues, '
          '${quest.totalPoints} points.',
        );
      } else {
        log('FAIL: Disabled AI generation succeeded.');
      }
    } on StateError catch (error) {
      final message = error.message.toString();

      final blockedByConfig =
          message == 'ARQuest is currently under maintenance.' ||
          message == 'AI quest generation is currently disabled.' ||
          message == '$gameMode mode is currently disabled.';

      if (!expected && blockedByConfig) {
        log('PASS: $gameMode AI blocked.');
        log(message);
      } else {
        log('FAIL: Unexpected error: $error');
      }
    } catch (error) {
      log('FAIL: Unexpected error: $error');
    }
  }

  Widget configTile(String name, bool value) {
    return ListTile(
      dense: true,
      title: Text(name),
      trailing: Text(
        value.toString().toUpperCase(),
        style: TextStyle(
          color: value ? Colors.green : Colors.red,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Remote Config Test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _ready ? 'Remote Config Ready' : 'Initializing Remote Config...',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          Text('Live updates: $_updateCount'),

          const Divider(),

          if (_ready) ...[
            configTile('ai_quest_enabled', _config.aiQuestEnabled),
            configTile('camera_mode_enabled', _config.cameraModeEnabled),
            configTile('map_mode_enabled', _config.mapModeEnabled),
            configTile('maintenance_mode', _config.maintenanceMode),

            const Divider(),

            ElevatedButton(
              onPressed: refreshConfig,
              child: const Text('Refresh Config'),
            ),

            ElevatedButton(
              onPressed: () => testAiGeneration('map'),
              child: const Text('Test Map AI'),
            ),

            ElevatedButton(
              onPressed: () => testAiGeneration('camera'),
              child: const Text('Test Camera AI'),
            ),
          ],

          const Divider(),

          const Text(
            'Test Logs',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          ..._logs.map(
            (message) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                message,
                style: TextStyle(
                  color: message.startsWith('PASS')
                      ? Colors.green
                      : message.startsWith('FAIL')
                      ? Colors.red
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
