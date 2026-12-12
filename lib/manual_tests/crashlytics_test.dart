import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../services/crashlytics_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await CrashlyticsService().initialize();

  runApp(const CrashlyticsTestApp());
}

class CrashlyticsTestApp extends StatelessWidget {
  const CrashlyticsTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: CrashlyticsTestPage(),
    );
  }
}

class CrashlyticsTestPage extends StatefulWidget {
  const CrashlyticsTestPage({super.key});

  @override
  State<CrashlyticsTestPage> createState() => _CrashlyticsTestPageState();
}

class _CrashlyticsTestPageState extends State<CrashlyticsTestPage> {
  final CrashlyticsService _service = CrashlyticsService();

  String _status = 'Ready to test';

  Future<void> testNonFatalError() async {
    try {
      throw Exception('ARQuest test non-fatal error');
    } catch (error, stackTrace) {
      await _service.recordError(
        error,
        stackTrace,
        reason: 'Manual Crashlytics test',
      );

      if (!mounted) return;

      setState(() {
        _status = 'Non-fatal error recorded';
      });
    }
  }

  Future<void> testCustomLog() async {
    await _service.log('ARQuest Crashlytics test log');

    await _service.setCustomKey('test_mode', true);

    await _service.setCustomKey('feature', 'crashlytics_test');

    if (!mounted) return;

    setState(() {
      _status = 'Custom log and keys recorded';
    });
  }

  void testFlutterError() {
    throw StateError('ARQuest Flutter framework test error');
  }

  void testAsyncError() {
    Future<void>.delayed(const Duration(seconds: 1), () {
      throw StateError('ARQuest asynchronous test error');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crashlytics Test')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Collection enabled: '
              '${_service.isCollectionEnabled}',
            ),
            const SizedBox(height: 20),
            Text(_status),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: testCustomLog,
              child: const Text('Test Custom Log'),
            ),
            ElevatedButton(
              onPressed: testNonFatalError,
              child: const Text('Test Non-Fatal Error'),
            ),
            ElevatedButton(
              onPressed: testFlutterError,
              child: const Text('Test Flutter Error'),
            ),
            ElevatedButton(
              onPressed: testAsyncError,
              child: const Text('Test Async Error'),
            ),
            ElevatedButton(
              onPressed: _service.forceCrash,
              child: const Text('Force Crash'),
            ),
          ],
        ),
      ),
    );
  }
}
