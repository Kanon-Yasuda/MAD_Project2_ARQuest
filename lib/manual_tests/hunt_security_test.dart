import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../firebase_options.dart';
import '../services/auth_service.dart';
import '../services/hunt_service.dart';

// Check client-side validation
Future<void> expectRejected(
  String name,
  Future<void> Function() action,
  String expectedMessage,
) async {
  try {
    await action();
  } catch (e) {
    if (e.toString() == 'Exception: $expectedMessage') {
      debugPrint('PASS: $name');
      return;
    }
    rethrow;
  }

  throw Exception('$name was not rejected');
}

// Check Firestore security rules
Future<void> expectDenied(String name, Future<void> Function() action) async {
  try {
    await action();
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      debugPrint('PASS: $name');
      return;
    }
    rethrow;
  }

  throw Exception('$name was not denied');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = AuthService();
  final service = HuntService();
  final db = FirebaseFirestore.instance;

  const email = String.fromEnvironment('TEST_EMAIL');
  const password = String.fromEnvironment('TEST_PASSWORD');
  const email2 = String.fromEnvironment('TEST_EMAIL2');
  const password2 = String.fromEnvironment('TEST_PASSWORD2');

  String result = '';

  Future<String> createTestHunt({
    String title = 'Security Test Hunt',
    String difficulty = 'easy',
    String gameMode = 'map',
  }) {
    return service.createHunt(
      title: title,
      description: 'Testing hunt security',
      difficulty: difficulty,
      gameMode: gameMode,
      boundary: {
        'latitude': 33.7530,
        'longitude': -84.3850,
        'radiusMeters': 500.0,
      },
    );
  }

  try {
    // Login as Account A
    await auth.signIn(email, password);

    final firstUser = FirebaseAuth.instance.currentUser;

    if (firstUser == null) {
      throw Exception('Account A login failed');
    }

    debugPrint('Account A login confirmed');
    debugPrint('Account A UID: ${firstUser.uid}');

    // Test 1: Invalid difficulty
    await expectRejected('1. Invalid difficulty', () async {
      await createTestHunt(difficulty: 'invalid');
    }, 'Invalid difficulty');

    // Test 2: Invalid game mode
    await expectRejected('2. Invalid game mode', () async {
      await createTestHunt(gameMode: 'invalid');
    }, 'Invalid game mode');

    // Test 3: Empty title
    await expectRejected('3. Empty title', () async {
      await createTestHunt(title: '');
    }, 'Title and description are required');

    final draftId = await createTestHunt();

    // Test 4: Publish without clues
    await expectRejected(
      '4. Publish without clues',
      () => service.publishHunt(draftId),
      'At least one clue is required',
    );

    await service.addClue(
      huntId: draftId,
      hint: 'Find the treasure',
      order: 1,
      latitude: 33.7531,
      longitude: -84.3851,
    );

    // Test 5: Duplicate clue order
    await expectRejected('5. Duplicate clue order', () async {
      await service.addClue(
        huntId: draftId,
        hint: 'Duplicate clue',
        order: 1,
        latitude: 33.7532,
        longitude: -84.3852,
      );
    }, 'Clue order already exists');

    // Test 6: Invalid GPS coordinates
    await expectRejected('6. Invalid GPS coordinates', () async {
      await service.addClue(
        huntId: draftId,
        hint: 'Invalid location',
        order: 2,
        latitude: 100.0,
        longitude: -84.3850,
      );
    }, 'Invalid location');

    final outsideId = await createTestHunt();

    await service.addClue(
      huntId: outsideId,
      hint: 'Outside boundary',
      order: 1,
      latitude: 34.0,
      longitude: -84.3850,
    );

    // Test 7: Clue outside boundary
    await expectRejected(
      '7. Clue outside boundary',
      () => service.publishHunt(outsideId),
      'Clue is outside the hunt boundary',
    );

    final publishedId = await createTestHunt();

    await service.addClue(
      huntId: publishedId,
      hint: 'Valid clue',
      order: 1,
      latitude: 33.7531,
      longitude: -84.3851,
    );

    await service.publishHunt(publishedId);

    // Verify published data directly from server
    final ownerCheck = await db
        .collection('hunts')
        .doc(publishedId)
        .get(const GetOptions(source: Source.server));

    if (!ownerCheck.exists || ownerCheck.data()?['isPublished'] != true) {
      throw Exception('Hunt was not published on server');
    }

    debugPrint('Published hunt ID: $publishedId');
    debugPrint('Server publish status: true');

    // Test 8: Direct write to published hunt
    await expectDenied('8. Add clue to published hunt', () async {
      final doc = db
          .collection('hunts')
          .doc(publishedId)
          .collection('clues')
          .doc();

      await doc.set({
        'clueId': doc.id,
        'hint': 'Extra clue',
        'order': 2,
        'latitude': 33.7532,
        'longitude': -84.3852,
        'points': 100,
        'radiusMeters': 20.0,
      });
    });

    // Login as Account B
    await auth.signOut();
    await auth.signIn(email2, password2);

    final secondUser = FirebaseAuth.instance.currentUser;

    if (secondUser == null ||
        secondUser.email != email2 ||
        secondUser.uid == firstUser.uid) {
      throw Exception('Account B login failed');
    }

    // Refresh authentication token
    await secondUser.getIdToken(true);

    debugPrint('Account B login confirmed');
    debugPrint('Account B UID: ${secondUser.uid}');

    // Temporary delay for authentication synchronization
    await Future.delayed(const Duration(seconds: 2));

    // Test 9: Read another user's private hunt
    await expectDenied('9. Read another user private hunt', () async {
      await db
          .collection('hunts')
          .doc(draftId)
          .get(const GetOptions(source: Source.server));
    });

    // Test 10: Update another user's hunt
    await expectDenied('10. Update another user hunt', () async {
      await db.collection('hunts').doc(draftId).update({
        'title': 'Unauthorized update',
      });
    });

    // Test 11: Read published hunt
    debugPrint('Starting Test 11');
    debugPrint('Reading published hunt: $publishedId');

    final published = await db
        .collection('hunts')
        .doc(publishedId)
        .get(const GetOptions(source: Source.server));

    if (!published.exists || published.data()?['isPublished'] != true) {
      throw Exception('Published hunt read failed');
    }

    debugPrint('PASS: 11. Read published hunt');

    // Test 12: Unauthenticated access
    await auth.signOut();

    if (FirebaseAuth.instance.currentUser != null) {
      throw Exception('Sign out failed');
    }

    await Future.delayed(const Duration(seconds: 2));

    await expectDenied('12. Unauthenticated access', () async {
      await db
          .collection('hunts')
          .doc(publishedId)
          .get(const GetOptions(source: Source.server));
    });

    result = 'Hunt security tests: 12/12 passed';
    debugPrint(result);
  } catch (e, stackTrace) {
    result = 'FAIL: $e';
    debugPrint(result);
    debugPrintStack(stackTrace: stackTrace);
  }

  runApp(
    MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Hunt Security Test')),
        body: Center(child: Text(result)),
      ),
    ),
  );
}
