import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../firebase_options.dart';
import '../services/fcm_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: FcmRegistrationTestPage(),
    ),
  );
}

class FcmRegistrationTestPage extends StatefulWidget {
  const FcmRegistrationTestPage({super.key});

  @override
  State<FcmRegistrationTestPage> createState() =>
      _FcmRegistrationTestPageState();
}

class _FcmRegistrationTestPageState extends State<FcmRegistrationTestPage> {
  final FcmService _fcmService = FcmService();

  final List<String> _logs = [];

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;

  String? _installationId;

  int _passed = 0;
  bool _running = false;

  void log(String message) {
    debugPrint(message);

    if (mounted) {
      setState(() {
        _logs.add(message);
      });
    }
  }

  void check(String name, bool result) {
    if (result) {
      _passed++;
      log('PASS: $name');
    } else {
      log('FAIL: $name');
    }
  }

  Future<void> runTests() async {
    setState(() {
      _running = true;
      _passed = 0;
      _logs.clear();
      _installationId = null;
    });

    try {
      // T1: Check FCM support.
      final supported = await _fcmService.isSupported();

      check('T1 - FCM is supported', supported);

      if (!supported) {
        throw StateError('FCM is not supported.');
      }

      // T2: Request notification permission.
      final allowed = await _fcmService.requestPermission();

      check('T2 - Notification permission granted', allowed);

      if (!allowed) {
        throw StateError('Notification permission denied.');
      }

      // T3: Verify permission status.
      final status = await _fcmService.getPermissionStatus();

      check(
        'T3 - Permission status verified',
        status == AuthorizationStatus.authorized ||
            status == AuthorizationStatus.provisional,
      );

      // Subscribe before calling register().
      final completer = Completer<String>();

      await _registrationSubscription?.cancel();

      _registrationSubscription = _fcmService.getRegisteredStream().listen(
        (installationId) {
          if (!completer.isCompleted) {
            completer.complete(installationId);
          }
        },
        onError: (Object error) {
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
      );

      // T4: Register the app instance.
      await _fcmService.register();

      check('T4 - Registration request completed', true);

      // T5: Wait for the installation ID.
      final installationId = await completer.future.timeout(
        const Duration(seconds: 60),
      );

      check(
        'T5 - Firebase Installation ID received',
        installationId.trim().isNotEmpty,
      );

      // Keep the full identifier out of terminal logs.
      if (mounted) {
        setState(() {
          _installationId = installationId;
        });
      }

      log('Installation ID length: ${installationId.length}');

      // Prepare to receive foreground messages.
      await _messageSubscription?.cancel();

      _messageSubscription = _fcmService.getForegroundMessageStream().listen((
        message,
      ) {
        log('Foreground message received');
        log('Title: ${message.notification?.title}');
        log('Body: ${message.notification?.body}');
      });

      log('Foreground message listener is ready.');
    } catch (error) {
      log('ERROR: $error');
    } finally {
      log('RESULT: $_passed / 5 tests passed');

      if (mounted) {
        setState(() {
          _running = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _registrationSubscription?.cancel();
    _messageSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FCM Registration Test'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              '$_passed / 5 Tests Passed',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: _passed == 5 ? Colors.green : Colors.blue,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _running ? null : runTests,
              child: const Text('Run FCM Test'),
            ),
            const SizedBox(height: 12),
            if (_running) const LinearProgressIndicator(),
            if (_installationId != null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Installation ID received successfully.',
                  style: TextStyle(color: Colors.green),
                ),
              ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  final message = _logs[index];

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(
                      message,
                      style: TextStyle(
                        fontSize: 13,
                        color: message.startsWith('PASS')
                            ? Colors.green
                            : message.startsWith('FAIL') ||
                                  message.startsWith('ERROR')
                            ? Colors.red
                            : Colors.black,
                      ),
                    ),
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
