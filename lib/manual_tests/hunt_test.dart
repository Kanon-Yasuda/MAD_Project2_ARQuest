import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../services/auth_service.dart';
import '../services/hunt_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = AuthService();
  final huntService = HuntService();

  const email = String.fromEnvironment('TEST_EMAIL');
  const password = String.fromEnvironment('TEST_PASSWORD');

  String result = '';

  try {
    // Test 1: Login
    await auth.signIn(email, password);
    debugPrint('PASS 1: User login');

    // Test 2: Create hunt
    final huntId = await huntService.createHunt(
      title: 'GSU Treasure Hunt',
      description: 'Explore the GSU campus',
      difficulty: 'easy',
      gameMode: 'map',
      boundary: {
        'latitude': 33.7530,
        'longitude': -84.3850,
        'radiusMeters': 500.0,
      },
    );

    debugPrint('PASS 2: Hunt created');
    debugPrint('Hunt ID: $huntId');

    // Test 3: Read hunt
    final hunt = await huntService.getHunt(huntId);

    if (hunt == null || hunt.title != 'GSU Treasure Hunt' || hunt.isPublished) {
      throw Exception('Hunt data is incorrect');
    }

    debugPrint('PASS 3: Hunt retrieved');

    // Test 4: Add clues
    await huntService.addClue(
      huntId: huntId,
      hint: 'Find the library',
      order: 1,
      latitude: 33.7531,
      longitude: -84.3851,
    );

    await huntService.addClue(
      huntId: huntId,
      hint: 'Find the student center',
      order: 2,
      latitude: 33.7535,
      longitude: -84.3852,
    );

    await huntService.addClue(
      huntId: huntId,
      hint: 'Find the final treasure',
      order: 3,
      latitude: 33.7538,
      longitude: -84.3853,
    );

    debugPrint('PASS 4: Three clues added');

    // Test 5: Check clue order
    final clues = await huntService.getClues(huntId);

    if (clues.length != 3) {
      throw Exception('Incorrect clue count');
    }

    for (int i = 0; i < clues.length; i++) {
      if (clues[i].order != i + 1) {
        throw Exception('Incorrect clue order');
      }

      debugPrint('Clue ${clues[i].order}: ${clues[i].hint}');
    }

    debugPrint('PASS 5: Clue order verified');

    // Test 6: Update hunt
    await huntService.updateHunt(
      huntId: huntId,
      title: 'Updated GSU Treasure Hunt',
      description: 'Explore and find three treasures',
    );

    final updatedHunt = await huntService.getHunt(huntId);

    if (updatedHunt?.title != 'Updated GSU Treasure Hunt') {
      throw Exception('Hunt update failed');
    }

    debugPrint('PASS 6: Hunt updated');

    // Test 7: Publish hunt
    await huntService.publishHunt(huntId);

    final publishedHunt = await huntService.getHunt(huntId);

    if (publishedHunt?.isPublished != true) {
      throw Exception('Hunt publish failed');
    }

    debugPrint('PASS 7: Hunt published');

    // Test 8: Published hunt list
    final publishedHunts = await huntService.getPublishedHunts().first;

    if (!publishedHunts.any((hunt) => hunt.huntId == huntId)) {
      throw Exception('Published hunt not found');
    }

    debugPrint('PASS 8: Published hunt found');

    result = 'Hunt tests: 8/8 passed';
    debugPrint(result);
  } catch (e) {
    result = 'FAIL: $e';
    debugPrint(result);
  }

  runApp(
    MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Hunt Test')),
        body: Center(child: Text(result)),
      ),
    ),
  );
}
