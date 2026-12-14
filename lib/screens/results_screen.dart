import 'package:flutter/material.dart';
import '../test/services/progress_service.dart';
import '../test/services/hunt_service.dart';
import '../test/models/progress_model.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final ProgressService progressService = ProgressService();
  final HuntService huntService = HuntService();

  List<ResultEntry> results = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadResults();
  }

  Future<void> loadResults() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final progressList = await progressService.getMyProgress();
      final completedHunts =
          progressList.where((progress) => progress.completed).toList();

      final loadedResults = <ResultEntry>[];

      for (final progress in completedHunts) {
        final hunt = await huntService.getHunt(progress.huntId);
        final clues = await huntService.getClues(progress.huntId);

        loadedResults.add(
          ResultEntry(
            progress: progress,
            huntTitle: hunt?.title ?? 'ARQuest Hunt',
            totalClues: clues.length,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        results = loadedResults;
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
        title: const Text('Hunt Results'),
        actions: [
          IconButton(
            onPressed: loadResults,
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
              : results.isEmpty
                  ? const Center(
                      child: Text('You have not completed a hunt yet.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final result = results[index];
                        final progress = result.progress;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.emoji_events,
                                  size: 50,
                                  color: Colors.amber,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Hunt Complete!',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  result.huntTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '${progress.score} Points',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${progress.completedClues.length} of '
                                  '${result.totalClues} clues completed',
                                ),
                                if (progress.completedAt != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Completed: '
                                    '${progress.completedAt!.toLocal()}',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

class ResultEntry {
  final ProgressModel progress;
  final String huntTitle;
  final int totalClues;

  ResultEntry({
    required this.progress,
    required this.huntTitle,
    required this.totalClues,
  });
}