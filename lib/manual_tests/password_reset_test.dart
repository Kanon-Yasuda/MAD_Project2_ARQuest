import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final auth = AuthService();

  const email = String.fromEnvironment('TEST_EMAIL');

  String message;

  if (email.isEmpty) {
    message = 'Missing test email';
    debugPrint('FAIL: $message');
  } else {
    try {
      await auth.resetPassword(email);

      message = 'Check your email';
      debugPrint('PASS: Password reset request');
    } catch (e) {
      message = 'Password reset failed';
      debugPrint('FAIL: $e');
    }
  }

  runApp(
    MaterialApp(
      home: Scaffold(body: Center(child: Text(message))),
    ),
  );
}
