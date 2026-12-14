import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MaterialApp(home: GoogleAuthTest()));
}

class GoogleAuthTest extends StatefulWidget {
  const GoogleAuthTest({super.key});

  @override
  State<GoogleAuthTest> createState() => _GoogleAuthTestState();
}

class _GoogleAuthTestState extends State<GoogleAuthTest> {
  final auth = AuthService();
  String message = 'Not signed in';

  Future<void> googleLogin() async {
    try {
      final result = await auth.signInWithGoogle();
      final email = result.user?.email;

      debugPrint('PASS: Google sign in');
      debugPrint('Current user: $email');

      if (!mounted) return;

      setState(() {
        message = 'Signed in: $email';
      });
    } catch (e) {
      debugPrint('Google sign in failed: $e');

      if (!mounted) return;

      setState(() {
        message = 'Sign in failed: $e';
      });
    }
  }

  Future<void> logout() async {
    try {
      await auth.signOut();

      debugPrint('PASS: Sign out');

      if (!mounted) return;

      setState(() {
        message = 'Not signed in';
      });
    } catch (e) {
      debugPrint('Sign out failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Auth Test')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: googleLogin,
              child: const Text('Sign in with Google'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: logout, child: const Text('Sign out')),
          ],
        ),
      ),
    );
  }
}
