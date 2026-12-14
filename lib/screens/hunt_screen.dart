import 'package:flutter/material.dart';

import '../test/services/ai_quest_service.dart';
import '../test/ai/generated_quest.dart';
import '../test/ai/sample_locations.dart';

import 'map_screen.dart';
import 'camera_screen.dart';

class HuntScreen extends StatefulWidget {
  const HuntScreen({super.key});

  @override
  State<HuntScreen> createState() => _HuntScreenState();
}

class _HuntScreenState extends State<HuntScreen> {
  String difficulty = 'easy';
  String gameMode = 'map';

  bool isLoading = false;
  String? errorMessage;
  String? huntId;
  GeneratedQuest? quest;

  Future<void> generateHunt() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      quest = null;
      huntId = null;
    });

    try {
      final service = AiQuestService();

      final newQuest = service.generateQuest(
        locations: SampleLocations.locations,
        difficulty: difficulty,
        gameMode: gameMode,
        centerLatitude: SampleLocations.centerLatitude,
        centerLongitude: SampleLocations.centerLongitude,
        radiusMeters: SampleLocations.radiusMeters,
      );

      final savedHuntId = await service.saveQuest(
        quest: newQuest,
        locations: SampleLocations.locations,
      );

      await service.publishQuest(savedHuntId);

      if (!mounted) return;

      setState(() {
        quest = newQuest;
        huntId = savedHuntId;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  void startHunt() {
    if (gameMode == 'map') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MapScreen(huntId: huntId!),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CameraScreen(huntId: huntId!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Your Hunt'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Choose Your Adventure',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Choose your difficulty and how you want to explore.',
            ),
            const SizedBox(height: 28),

            const Text(
              'Difficulty',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              value: difficulty,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Select difficulty',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'easy',
                  child: Text('Easy - 3 clues'),
                ),
                DropdownMenuItem(
                  value: 'medium',
                  child: Text('Medium - 5 clues'),
                ),
                DropdownMenuItem(
                  value: 'hard',
                  child: Text('Hard - 7 clues'),
                ),
              ],
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          difficulty = value;
                          quest = null;
                          huntId = null;
                        });
                      }
                    },
            ),

            const SizedBox(height: 28),

            const Text(
              'Game Mode',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              value: gameMode,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Select game mode',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'map',
                  child: Text('Map Mode'),
                ),
                DropdownMenuItem(
                  value: 'camera',
                  child: Text('Camera Mode'),
                ),
              ],
              onChanged: isLoading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          gameMode = value;
                          quest = null;
                          huntId = null;
                        });
                      }
                    },
            ),

            const SizedBox(height: 28),

            const Text(
              'How to Play',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              '1. Generate your treasure hunt.\n'
              '2. Follow the clues to find treasures.\n'
              '3. Complete each clue to earn points.\n'
              '4. Finish the hunt and view your results.',
            ),

            const SizedBox(height: 12),
            const Text(
              'Location note: This test version uses sample locations '
              'around downtown Atlanta.',
              style: TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 28),

            ElevatedButton(
              onPressed: isLoading ? null : generateHunt,
              child: isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Generate Hunt'),
            ),

            if (errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ],

            if (quest != null) ...[
              const SizedBox(height: 24),
              const Divider(),
              const Text(
                'Your Hunt Is Ready!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text('Quest: ${quest!.title}'),
              Text('Difficulty: ${quest!.difficulty}'),
              Text('Clues: ${quest!.clueCount}'),
              Text('Total Points: ${quest!.totalPoints}'),
              const SizedBox(height: 8),
              Text(quest!.description),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: startHunt,
                child: const Text('Start Hunt'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}