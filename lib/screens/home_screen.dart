import 'package:flutter/material.dart';

import '../test/services/auth_service.dart';
import '../test/services/firestore_service.dart';
import '../test/models/user_model.dart';

import 'hunt_screen.dart';
import 'map_screen.dart';
import 'camera_screen.dart';
import 'progress_screen.dart';
import 'results_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ARQuest Home'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FutureBuilder<UserModel?>(
              future: user == null
                  ? Future.value(null)
                  : FirestoreService().getUser(user.uid),
              builder: (context, snapshot) {
                final username = snapshot.data?.username;

                return Text(
                  username == null
                      ? 'Welcome to ARQuest!'
                      : 'Welcome, $username!',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Ready for your next adventure?',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HuntScreen(),
                  ),
                );
              },
              child: const Text('Start a Hunt'),
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MapScreen(),
                  ),
                );
              },
              child: const Text('Map Mode'),
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CameraScreen(huntId: 'default_hunt_id'),
                  ),
                );
              },
              child: const Text('Camera Mode'),
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProgressScreen(),
                  ),
                );
              },
              child: const Text('My Progress'),
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ResultsScreen(),
                  ),
                );
              },
              child: const Text('Results'),
            ),
          ],
        ),
      ),
    );
  }
}