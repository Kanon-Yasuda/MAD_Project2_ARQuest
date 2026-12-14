import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../firebase_options.dart';
import '../services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = AuthService();

  const email = String.fromEnvironment('TEST_EMAIL');
  const password = String.fromEnvironment('TEST_PASSWORD');

  if (email.isEmpty || password.isEmpty) {
    debugPrint('FAIL: Missing test email or password');
    return;
  }

  try {
    // Test valid login
    await auth.signIn(email, password);
    debugPrint('PASS: Valid login');

    // Test sign out
    await auth.signOut();
    debugPrint('PASS: Sign out');

    // Test invalid password
    try {
      await auth.signIn(email, '${password}Wrong');
      debugPrint('FAIL: Invalid password accepted');
      await auth.signOut();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        debugPrint('PASS: Invalid login rejected');
      } else {
        debugPrint('FAIL: Unexpected error: ${e.code}');
      }
    }

    // Test duplicate signup
    try {
      await auth.signUp(email, password);
      debugPrint('FAIL: Duplicate email accepted');
      await auth.signOut();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        debugPrint('PASS: Duplicate signup rejected');
      } else {
        debugPrint('FAIL: Unexpected error: ${e.code}');
      }
    }
  } catch (e) {
    debugPrint('FAIL: $e');
  }
}
