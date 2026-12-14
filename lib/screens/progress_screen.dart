import 'package:flutter/material.dart';

import '../test/services/progress_service.dart';
import '../test/services/hunt_service.dart';
import '../test/models/progress_model.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final ProgressService progressService = ProgressService();
  final HuntService huntService = HuntService();

  List<ProgressEntry> entries = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadProgress();
  }

  Future<void> loadProgress() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final progressList = await progressService.getMyProgress();
      final loadedEntries = <ProgressEntry>[];

      for (final progress in progressList) {
        final hunt = await huntService.getHunt(progress.huntId);
        final clues = await huntService.getClues(progress.huntId);

        loadedEntries.add(
          ProgressEntry(
            progress: progress,
            huntTitle: hunt?.title ?? 'ARQuest Hunt',
            totalClues: clues.length,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        entries = loadedEntries;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Progress'),
        actions: [
          IconButton(
            onPressed: loadProgress,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(errorMessage!),
                  ),
                )
              : entries.isEmpty
                  ? const Center(
                      child: Text('You have no saved hunt progress yet.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final progress = entry.progress;
                        final total = entry.totalClues;
                        final completed = progress.completedClues.length;
                        final remaining =
                            (total - completed).clamp(0, total);
                        final percentage =
                            total == 0 ? 0.0 : completed / total;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.huntTitle,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text('Points earned: ${progress.score}'),
                                Text(
                                  'Completed clues: $completed / $total',
                                ),
                                Text('Remaining clues: $remaining'),
                                const SizedBox(height: 12),
                                LinearProgressIndicator(
                                  value: percentage.clamp(0.0, 1.0),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  progress.completed
                                      ? 'Hunt completed'
                                      : 'Hunt in progress',
                                  style: TextStyle(
                                    color: progress.completed
                                        ? Colors.green
                                        : Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

class ProgressEntry {
  final ProgressModel progress;
  final String huntTitle;
  final int totalClues;

  ProgressEntry({
    required this.progress,
    required this.huntTitle,
    required this.totalClues,
  });
}