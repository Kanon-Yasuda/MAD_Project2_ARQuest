import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../firebase_options.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = AuthService();
  final firestore = FirestoreService();

  const email = String.fromEnvironment('TEST_EMAIL');
  const password = String.fromEnvironment('TEST_PASSWORD');

  String message = 'Test failed';

  try {
    if (email.isEmpty || password.isEmpty) {
      throw Exception('Missing test credentials');
    }

    // Test 1: Login
    await auth.signIn(email, password);

    final user = FirebaseAuth.instance.currentUser!;

    debugPrint('PASS: User login');

    // Test 2: Create user profile
    final profile = UserModel(
      userId: user.uid,
      username: 'TestPlayer',
      email: user.email!,
    );

    await firestore.createUser(profile);
    debugPrint('PASS: Create user profile');

    // Test 3: Read user profile
    final savedUser = await firestore.getUser(user.uid);

    if (savedUser == null) {
      throw Exception('User profile not found');
    }

    debugPrint('PASS: Read user profile');
    debugPrint('Username: ${savedUser.username}');
    debugPrint('Total points: ${savedUser.totalPoints}');

    // Test 4: Update username
    await firestore.updateUsername(user.uid, 'ARQuestPlayer');

    final updatedUser = await firestore.getUser(user.uid);

    if (updatedUser?.username != 'ARQuestPlayer') {
      throw Exception('Username update failed');
    }

    debugPrint('PASS: Update username');

    // Test 5: Update preferences
    await firestore.updatePreferences(user.uid, {'gameMode': 'map'});

    final finalUser = await firestore.getUser(user.uid);

    if (finalUser?.preferences['gameMode'] != 'map') {
      throw Exception('Preferences update failed');
    }

    debugPrint('PASS: Update preferences');

    message = 'All Firestore tests passed!';
    debugPrint(message);
  } catch (e) {
    debugPrint('FAIL: $e');
  }

  runApp(
    MaterialApp(
      home: Scaffold(body: Center(child: Text(message))),
    ),
  );
}
