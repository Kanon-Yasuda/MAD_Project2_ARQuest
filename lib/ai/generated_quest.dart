import '../models/clue_model.dart';

class GeneratedQuest {
  final String title;
  final String description;
  final String difficulty;
  final String gameMode;
  final Map<String, dynamic> boundary;
  final List<ClueModel> clues;
  final List<String> locationIds;
  final String generationMethod;
  final int seed;

  const GeneratedQuest({
    required this.title,
    required this.description,
    required this.difficulty,
    required this.gameMode,
    required this.boundary,
    required this.clues,
    required this.locationIds,
    required this.generationMethod,
    required this.seed,
  });

  // Calculate the total available points.
  int get totalPoints {
    return clues.fold(0, (total, clue) => total + clue.points);
  }

  // Get the number of clues.
  int get clueCount {
    return clues.length;
  }

  // Create a signature for novelty evaluation.
  String get signature {
    return locationIds.join('|');
  }
}
