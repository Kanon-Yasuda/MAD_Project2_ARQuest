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

  await auth.signIn(email, password);

  final uid = FirebaseAuth.instance.currentUser!.uid;

  runApp(
    MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Firestore Realtime Test')),
        body: Center(
          child: StreamBuilder<UserModel?>(
            stream: firestore.getUserStream(uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Error: ${snapshot.error}');
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const CircularProgressIndicator();
              }

              final user = snapshot.data;

              if (user == null) {
                return const Text('User not found');
              }

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Username: ${user.username}'),
                  Text('Total Points: ${user.totalPoints}'),
                  Text('Game Mode: ${user.preferences['gameMode']}'),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
