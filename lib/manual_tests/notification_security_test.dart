import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../config/emulator_config.dart';
import '../firebase_options.dart';
import '../services/hunt_service.dart';
import '../services/progress_service.dart';
import '../services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: NotificationSecurityTestPage(),
    ),
  );
}

class NotificationSecurityTestPage extends StatefulWidget {
  const NotificationSecurityTestPage({super.key});

  @override
  State<NotificationSecurityTestPage> createState() =>
      _NotificationSecurityTestPageState();
}

class _NotificationSecurityTestPageState
    extends State<NotificationSecurityTestPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final HuntService _huntService = HuntService();
  final ProgressService _progressService = ProgressService();
  final NotificationService _notificationService = NotificationService();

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

  // Confirm that Firestore rejects an operation.
  Future<void> expectDenied(String name, Future<void> Function() action) async {
    try {
      await action();
      check(name, false);
    } on FirebaseException catch (error) {
      check(name, error.code == 'permission-denied');

      if (error.code != 'permission-denied') {
        log('Unexpected error: ${error.code}');
      }
    }
  }

  // Allow authentication changes to synchronize.
  Future<void> syncAuth() async {
    await _auth.currentUser?.getIdToken(true);

    await Future<void>.delayed(const Duration(seconds: 2));
  }

  Future<void> runTests() async {
    try {
      await _auth.signOut();

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      const password = 'LocalTest123!';

      // Create the notification owner.
      final owner = await _auth.createUserWithEmailAndPassword(
        email: 'notification.owner.$timestamp@example.com',
        password: password,
      );

      await syncAuth();

      final ownerId = owner.user!.uid;

      // Create a test hunt.
      final huntId = await _huntService.createHunt(
        title: 'Notification Security Hunt',
        description: 'Security test hunt',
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
        hint: 'Find the treasure.',
        order: 1,
        latitude: 33.7531,
        longitude: -84.3851,
        points: 100,
      );

      await _huntService.publishHunt(huntId);

      final clues = await _huntService.getClues(huntId);

      await _progressService.startHunt(huntId);

      await _progressService.completeClue(
        huntId: huntId,
        clueId: clues.first.clueId,
        latitude: clues.first.latitude,
        longitude: clues.first.longitude,
      );

      final notificationId = '${ownerId}_$huntId';

      final notificationRef = _db
          .collection('notifications')
          .doc(notificationId);

      // Wait for the Firestore trigger.
      bool notificationCreated = false;

      for (int i = 0; i < 40; i++) {
        final notification = await _notificationService.getNotification(
          notificationId,
        );

        if (notification != null) {
          notificationCreated = true;
          break;
        }

        await Future<void>.delayed(const Duration(milliseconds: 500));
      }

      if (!notificationCreated) {
        throw StateError('Notification was not created.');
      }

      log('Test notification created.');

      // T1: Owner can read the notification.
      final ownerSnapshot = await notificationRef.get(
        const GetOptions(source: Source.server),
      );

      check(
        'T1 - Owner can read notification',
        ownerSnapshot.exists && ownerSnapshot.data()?['userId'] == ownerId,
      );

      // T2: Owner can mark notification as read.
      await notificationRef.update({'isRead': true});

      final readSnapshot = await notificationRef.get(
        const GetOptions(source: Source.server),
      );

      check(
        'T2 - Owner can mark notification as read',
        readSnapshot.data()?['isRead'] == true,
      );

      // T3: Client cannot create fake notifications.
      await expectDenied('T3 - Direct notification creation denied', () async {
        final fakeRef = _db.collection('notifications').doc('fake_$timestamp');

        await fakeRef.set({
          'notificationId': fakeRef.id,
          'userId': ownerId,
          'huntId': huntId,
          'type': 'hunt_completed',
          'title': 'Fake notification',
          'body': 'Fake reward',
          'score': 1000,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      // T4: Owner cannot modify the score.
      await expectDenied('T4 - Score modification denied', () async {
        await notificationRef.update({'score': 9999});
      });

      // T5: Owner cannot modify the title.
      await expectDenied('T5 - Title modification denied', () async {
        await notificationRef.update({'title': 'Modified title'});
      });

      // T6: Owner cannot modify the body.
      await expectDenied('T6 - Body modification denied', () async {
        await notificationRef.update({'body': 'Modified message'});
      });

      // T7: Owner cannot change ownership.
      await expectDenied('T7 - Ownership modification denied', () async {
        await notificationRef.update({'userId': 'another-user'});
      });

      // T8: Owner cannot delete notifications.
      await expectDenied('T8 - Owner deletion denied', () async {
        await notificationRef.delete();
      });

      // Create a second authenticated user.
      await _auth.signOut();

      final other = await _auth.createUserWithEmailAndPassword(
        email: 'notification.other.$timestamp@example.com',
        password: password,
      );

      await syncAuth();

      if (other.user!.uid == ownerId) {
        throw StateError('Test accounts must be different.');
      }

      log('Second test account created.');

      // T9: Another user cannot read the notification.
      await expectDenied('T9 - Other user read denied', () async {
        await notificationRef.get(const GetOptions(source: Source.server));
      });

      // T10: Another user cannot update the notification.
      await expectDenied('T10 - Other user update denied', () async {
        await notificationRef.update({'isRead': false});
      });

      // T11: Another user cannot delete the notification.
      await expectDenied('T11 - Other user deletion denied', () async {
        await notificationRef.delete();
      });

      // T12: Signed-out users cannot read notifications.
      await _auth.signOut();
      await syncAuth();

      await expectDenied('T12 - Signed-out read denied', () async {
        await notificationRef.get(const GetOptions(source: Source.server));
      });
    } catch (error, stackTrace) {
      log('ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      log('RESULT: $_passed / 12 tests passed');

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
        title: const Text('Notification Security Test'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              '$_passed / 12 Tests Passed',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: _passed == 12 ? Colors.green : Colors.blue,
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
