import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../firebase_options.dart';
import '../services/auth_service.dart';

// Check if Firestore blocks unauthorized access
Future<bool> expectDenied(
  String testName,
  Future<void> Function() action,
) async {
  try {
    await action();
    debugPrint('FAIL: $testName was allowed');
    return false;
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      debugPrint('PASS: $testName blocked');
      return true;
    }

    debugPrint('FAIL: $testName - ${e.code}');
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = AuthService();
  final db = FirebaseFirestore.instance;

  const email = String.fromEnvironment('TEST_EMAIL');
  const password = String.fromEnvironment('TEST_PASSWORD');

  int passed = 0;
  const total = 6;

  try {
    if (email.isEmpty || password.isEmpty) {
      throw Exception('Missing test credentials');
    }

    await auth.signIn(email, password);

    final uid = FirebaseAuth.instance.currentUser!.uid;

    final ownProfile = db.collection('users').doc(uid);
    final otherProfile = db.collection('users').doc('other_test_user');

    // Test 1: Read own profile
    final doc = await ownProfile.get(const GetOptions(source: Source.server));

    if (!doc.exists) {
      throw Exception('Create your test profile first');
    }

    debugPrint('PASS: Read own profile');
    passed++;

    // Test 2: Read another user path
    if (await expectDenied('Read other profile', () async {
      await otherProfile.get(const GetOptions(source: Source.server));
    })) {
      passed++;
    }

    // Test 3: Write another user path
    if (await expectDenied('Write other profile', () async {
      await otherProfile.set({'username': 'Unauthorized'});
    })) {
      passed++;
    }

    // Test 4: Change own points
    if (await expectDenied('Change own points', () async {
      await ownProfile.update({'totalPoints': 99999});
    })) {
      passed++;
    }

    // Test 5: Delete own profile
    if (await expectDenied('Delete own profile', () async {
      await ownProfile.delete();
    })) {
      passed++;
    }

    // Test 6: Read profile without login
    await auth.signOut();

    if (await expectDenied('Read without login', () async {
      await ownProfile.get(const GetOptions(source: Source.server));
    })) {
      passed++;
    }
  } catch (e) {
    debugPrint('FAIL: $e');
  }

  final message = 'Security tests: $passed/$total passed';

  debugPrint(message);

  runApp(
    MaterialApp(
      home: Scaffold(body: Center(child: Text(message))),
    ),
  );
}
