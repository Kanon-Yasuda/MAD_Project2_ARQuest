import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../config/emulator_config.dart';
import '../firebase_options.dart';
import '../models/notification_model.dart';
import '../services/hunt_service.dart';
import '../services/device_service.dart';
import '../services/progress_service.dart';
import '../services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PushIntegrationTestPage(),
    ),
  );
}

class PushIntegrationTestPage extends StatefulWidget {
  const PushIntegrationTestPage({super.key});

  @override
  State<PushIntegrationTestPage> createState() =>
      _PushIntegrationTestPageState();
}

class _PushIntegrationTestPageState extends State<PushIntegrationTestPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final HuntService _huntService = HuntService();
  final ProgressService _progressService = ProgressService();
  final NotificationService _notificationService = NotificationService();

  final DeviceService _deviceService = DeviceService();

  final List<String> _logs = [];

  int _passed = 0;
  bool _finished = false;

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

  void check(String name, bool result) {
    if (result) {
      _passed++;
      log('PASS: $name');
    } else {
      log('FAIL: $name');
    }
  }

  // Wait for the asynchronous Firestore trigger.
  Future<NotificationModel> waitForNotification(String notificationId) async {
    for (int i = 0; i < 40; i++) {
      final notification = await _notificationService.getNotification(
        notificationId,
      );

      if (notification != null) {
        return notification;
      }

      await Future<void>.delayed(const Duration(milliseconds: 500));
    }

    throw StateError('Notification was not created.');
  }

  // Create and publish a hunt with two clues.
  Future<String> createTestHunt(String title) async {
    final huntId = await _huntService.createHunt(
      title: title,
      description: 'Notification functional test',
      difficulty: 'easy',
      gameMode: 'map',
      boundary: {
        'latitude': 33.7530,
        'longitude': -84.3850,
        'radiusMeters': 500.0,
      },
    );

    await _huntService.addClue(
      huntId: huntId,
      hint: 'Find the first treasure.',
      order: 1,
      latitude: 33.7531,
      longitude: -84.3851,
      points: 100,
    );

    await _huntService.addClue(
      huntId: huntId,
      hint: 'Find the final treasure.',
      order: 2,
      latitude: 33.7535,
      longitude: -84.3852,
      points: 100,
    );

    await _huntService.publishHunt(huntId);

    return huntId;
  }

  Future<void> runTests() async {
    try {
      await _auth.signOut();

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final credential = await _auth.createUserWithEmailAndPassword(
        email: 'push.$timestamp@example.com',
        password: 'LocalTest123!',
      );

      await credential.user!.getIdToken(true);

      final userId = credential.user!.uid;

      // T1: Create a test account.
      check('T1 - Test account created', _auth.currentUser?.uid == userId);

      final deviceA = 'push_a_$timestamp';
      final deviceB = 'push_b_$timestamp';
      final deviceC = 'push_c_$timestamp';

      await _deviceService.registerDevice(installationId: deviceA);
      await _deviceService.registerDevice(installationId: deviceB);
      await _deviceService.setDeviceEnabled(
        installationId: deviceB,
        enabled: false,
      );
      check(
        'T13 - Enabled device registered',
        (await _deviceService.getDevice(deviceA))?.enabled == true,
      );
      check(
        'T14 - Disabled device registered',
        (await _deviceService.getDevice(deviceB))?.enabled == false,
      );

      await _auth.signOut();
      final other = await _auth.createUserWithEmailAndPassword(
        email: 'push.other.$timestamp@example.com',
        password: 'LocalTest123!',
      );
      await other.user!.getIdToken(true);
      await Future<void>.delayed(const Duration(seconds: 2));
      await _deviceService.registerDevice(installationId: deviceC);
      check(
        'T15 - Other account device registered',
        other.user!.uid != userId &&
            (await _deviceService.getDevice(deviceC))?.enabled == true,
      );

      await _auth.signOut();
      await _auth.signInWithEmailAndPassword(
        email: 'push.$timestamp@example.com',
        password: 'LocalTest123!',
      );
      await _auth.currentUser!.getIdToken(true);
      await Future<void>.delayed(const Duration(seconds: 2));
      final eligible = (await _deviceService.getMyDevices())
          .where((device) => device.enabled)
          .toList();
      check(
        'T16 - Only device A eligible in client query',
        eligible.length == 1 && eligible.single.installationId == deviceA,
      );
      log('Expected emulator target: $deviceA');

      const huntTitle = 'Notification Treasure Hunt';

      final huntId = await createTestHunt(huntTitle);

      final notificationId = '${userId}_$huntId';

      final hunt = await _huntService.getHunt(huntId);
      final clues = await _huntService.getClues(huntId);

      // T2: Create and publish a hunt.
      check(
        'T2 - Hunt created and published',
        hunt?.isPublished == true && clues.length == 2,
      );

      log('Hunt ID: $huntId');

      await _progressService.startHunt(huntId);

      // T3: No notification when the game starts.
      final initialNotification = await _notificationService.getNotification(
        notificationId,
      );

      check(
        'T3 - No notification before completion',
        initialNotification == null,
      );

      await _progressService.completeClue(
        huntId: huntId,
        clueId: clues[0].clueId,
        latitude: clues[0].latitude,
        longitude: clues[0].longitude,
      );

      await Future<void>.delayed(const Duration(seconds: 2));

      // T4: No notification after the first clue.
      final firstClueNotification = await _notificationService.getNotification(
        notificationId,
      );

      check(
        'T4 - No notification after first clue',
        firstClueNotification == null,
      );

      // Subscribe before completing the final clue.
      final liveNotificationFuture = _notificationService
          .getMyNotificationsStream()
          .firstWhere(
            (items) =>
                items.any((item) => item.notificationId == notificationId),
          )
          .timeout(const Duration(seconds: 30));

      // T5: Complete the final clue.
      final result = await _progressService.completeClue(
        huntId: huntId,
        clueId: clues[1].clueId,
        latitude: clues[1].latitude,
        longitude: clues[1].longitude,
      );

      check(
        'T5 - Hunt completed successfully',
        result['completed'] == true && result['score'] == 200,
      );

      // T6: Wait for the automatic notification.
      final notification = await waitForNotification(notificationId);

      check(
        'T6 - Notification automatically created',
        notification.notificationId == notificationId,
      );

      log('Notification ID: $notificationId');

      // T7: Validate notification data.
      check(
        'T7 - Notification data is correct',
        notification.userId == userId &&
            notification.huntId == huntId &&
            notification.type == 'hunt_completed' &&
            notification.title == 'Hunt Completed!' &&
            notification.body.contains(huntTitle) &&
            notification.score == 200 &&
            notification.isRead == false,
      );

      // T8: Verify real-time updates.
      final liveNotifications = await liveNotificationFuture;

      check(
        'T8 - Real-time notification received',
        liveNotifications.any((item) => item.notificationId == notificationId),
      );

      // T9: Verify unread count.
      final unreadCount = await _notificationService.getUnreadCount();

      check('T9 - Unread notification count is correct', unreadCount == 1);

      // T10: Mark one notification as read.
      await _notificationService.markAsRead(notificationId);

      final readNotification = await _notificationService.getNotification(
        notificationId,
      );

      check(
        'T10 - Notification marked as read',
        readNotification?.isRead == true &&
            await _notificationService.getUnreadCount() == 0,
      );

      // Create a second hunt for the mark-all test.
      final secondHuntId = await createTestHunt('Second Treasure Hunt');

      final secondClues = await _huntService.getClues(secondHuntId);

      await _progressService.startHunt(secondHuntId);

      for (final clue in secondClues) {
        await _progressService.completeClue(
          huntId: secondHuntId,
          clueId: clue.clueId,
          latitude: clue.latitude,
          longitude: clue.longitude,
        );
      }

      final secondNotificationId = '${userId}_$secondHuntId';

      await waitForNotification(secondNotificationId);

      final unreadBefore = await _notificationService.getUnreadCount();

      await _notificationService.markAllAsRead();

      final allNotifications = await _notificationService.getMyNotifications();

      // T11: Mark all notifications as read.
      check(
        'T11 - All notifications marked as read',
        unreadBefore == 1 &&
            allNotifications.length == 2 &&
            allNotifications.every((item) => item.isRead) &&
            await _notificationService.getUnreadCount() == 0,
      );

      // T12: Repeat the final clue request.
      final duplicateResult = await _progressService.completeClue(
        huntId: huntId,
        clueId: clues[1].clueId,
        latitude: clues[1].latitude,
        longitude: clues[1].longitude,
      );

      await Future<void>.delayed(const Duration(seconds: 2));

      final finalNotifications = await _notificationService
          .getMyNotifications();

      final originalNotification = await _notificationService.getNotification(
        notificationId,
      );

      check(
        'T12 - Duplicate notification prevented',
        duplicateResult['alreadyCompleted'] == true &&
            finalNotifications.length == 2 &&
            finalNotifications
                    .where((item) => item.notificationId == notificationId)
                    .length ==
                1 &&
            originalNotification?.isRead == true &&
            originalNotification?.createdAt == notification.createdAt,
      );

      log('Total notifications: ${finalNotifications.length}');
      log(
        'Unread notifications: '
        '${await _notificationService.getUnreadCount()}',
      );
    } catch (error, stackTrace) {
      log('ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      log('RESULT: $_passed / 16 tests passed');

      if (mounted) {
        setState(() {
          _finished = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Push Integration Test'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              '$_passed / 16 Tests Passed',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: _passed == 16 ? Colors.green : Colors.blue,
              ),
            ),
            const SizedBox(height: 12),
            if (!_finished) const LinearProgressIndicator(),
            const SizedBox(height: 12),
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
