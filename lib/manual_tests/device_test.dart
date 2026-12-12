import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import '../firebase_options.dart';
import '../config/emulator_config.dart';
import '../services/device_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DeviceTestPage(),
    ),
  );
}

class DeviceTestPage extends StatefulWidget {
  const DeviceTestPage({super.key});

  @override
  State<DeviceTestPage> createState() => _DeviceTestPageState();
}

class _DeviceTestPageState extends State<DeviceTestPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final DeviceService _service = DeviceService();

  final List<String> _logs = [];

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

  void check(String name, bool condition) {
    if (condition) {
      _passed++;
      log('PASS: $name');
    } else {
      log('FAIL: $name');
    }
  }

  Future<bool> isDenied(Future<void> Function() action) async {
    try {
      await action();
      return false;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied';
    }
  }

  Future<void> runTests() async {
    setState(() {
      _logs.clear();
      _passed = 0;
      _running = true;
    });

    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final deviceId = 'test_device_$timestamp';
    final secondDeviceId = 'second_device_$timestamp';

    const password = 'LocalTest123!';

    try {
      await _auth.signOut();

      // T1: Create a test account.
      final account = await _auth.createUserWithEmailAndPassword(
        email: 'device.$timestamp@example.com',
        password: password,
      );

      final userId = account.user!.uid;

      check('T1: Test account created', userId.isNotEmpty);

      // T2: Register a device.
      final result = await _service.registerDevice(installationId: deviceId);

      check(
        'T2: Device registered',
        result['success'] == true && result['alreadyRegistered'] == false,
      );

      // T3: Verify saved device data.
      final device = await _service.getDevice(deviceId);

      check(
        'T3: Device data verified',
        device != null &&
            device.userId == userId &&
            device.installationId == deviceId &&
            device.platform == 'android' &&
            device.enabled,
      );

      // T4: Register the same device again.
      final duplicate = await _service.registerDevice(installationId: deviceId);

      final devices = await _service.getMyDevices();

      check(
        'T4: Duplicate registration prevented',
        duplicate['alreadyRegistered'] == true && devices.length == 1,
      );

      // T5: Original creation date is preserved.
      final registeredAgain = await _service.getDevice(deviceId);

      check(
        'T5: Creation date preserved',
        device != null &&
            registeredAgain != null &&
            device.createdAt == registeredAgain.createdAt,
      );

      // T6: Disable notifications.
      await _service.setDeviceEnabled(installationId: deviceId, enabled: false);

      final disabled = await _service.getDevice(deviceId);

      check('T6: Notifications disabled', disabled?.enabled == false);

      // T7: Enable notifications.
      await _service.setDeviceEnabled(installationId: deviceId, enabled: true);

      final enabled = await _service.getDevice(deviceId);

      check('T7: Notifications enabled', enabled?.enabled == true);

      // T8: Register another device.
      await _service.registerDevice(installationId: secondDeviceId);

      final multipleDevices = await _service.getMyDevices();

      check('T8: Multiple devices supported', multipleDevices.length == 2);

      // T9: Direct ownership modification is denied.
      final ownerChangeDenied = await isDenied(() async {
        await _db.collection('devices').doc(deviceId).update({
          'userId': 'another_user',
        });
      });

      check('T9: Ownership modification denied', ownerChangeDenied);

      // T10: Create another user.
      await _auth.signOut();

      await _auth.createUserWithEmailAndPassword(
        email: 'other.device.$timestamp@example.com',
        password: password,
      );

      await _auth.currentUser!.getIdToken(true);

      await Future<void>.delayed(const Duration(seconds: 2));

      final otherUserId = _auth.currentUser!.uid;

      check('T10: Second account created', otherUserId != userId);

      // T11: Another user cannot read the device.
      final readDenied = await isDenied(() async {
        await _db
            .collection('devices')
            .doc(deviceId)
            .get(const GetOptions(source: Source.server));
      });

      check('T11: Unauthorized read denied', readDenied);

      // T12: Another user cannot register the same device.
      bool registrationDenied = false;

      try {
        await _service.registerDevice(installationId: deviceId);
      } on FirebaseFunctionsException catch (e) {
        registrationDenied = e.code == 'permission-denied';
      }

      check('T12: Device takeover denied', registrationDenied);

      // T13: Another user cannot modify the device.
      final updateDenied = await isDenied(() async {
        await _db.collection('devices').doc(deviceId).update({
          'enabled': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      check('T13: Unauthorized update denied', updateDenied);

      // T14: Another user cannot delete the device.
      final deleteDenied = await isDenied(() async {
        await _db.collection('devices').doc(deviceId).delete();
      });

      check('T14: Unauthorized deletion denied', deleteDenied);

      // T15: Sign back in and remove both devices.
      await _auth.signOut();

      await _auth.signInWithEmailAndPassword(
        email: 'device.$timestamp@example.com',
        password: password,
      );

      await _auth.currentUser!.getIdToken(true);

      await Future<void>.delayed(const Duration(seconds: 2));

      await _service.removeDevice(deviceId);
      await _service.removeDevice(secondDeviceId);

      final remaining = await _service.getMyDevices();

      check('T15: Devices removed successfully', remaining.isEmpty);

      // T16: Signed-out registration is denied.
      await _auth.signOut();

      bool signedOutDenied = false;

      try {
        await FirebaseFunctions.instanceFor(region: 'us-central1')
            .httpsCallable('registerDevice')
            .call({'installationId': deviceId, 'platform': 'android'});
      } on FirebaseFunctionsException catch (e) {
        signedOutDenied = e.code == 'unauthenticated';
      }

      check('T16: Signed-out registration denied', signedOutDenied);
    } catch (e) {
      log('ERROR: $e');
    } finally {
      log('==============================');
      log('RESULT: $_passed/16 tests passed');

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
      appBar: AppBar(title: const Text('Device Registration Test')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _running ? null : runTests,
              child: const Text('Run Device Test'),
            ),
            const SizedBox(height: 12),
            Text(
              'Passed: $_passed/16',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (_running) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  final message = _logs[index];

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: message.startsWith('PASS')
                            ? Colors.green
                            : message.startsWith('FAIL') ||
                                  message.startsWith('ERROR')
                            ? Colors.red
                            : null,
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
