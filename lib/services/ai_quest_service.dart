import '../ai/generated_quest.dart';
import '../ai/location_metadata.dart';
import '../ai/quest_generator.dart';
import '../ai/quest_validator.dart';
import 'hunt_service.dart';

class AiQuestService {
  final QuestGenerator _generator = QuestGenerator();
  final QuestValidator _validator = QuestValidator();
  final HuntService _huntService = HuntService();

  // Generate and validate an AI quest.
  GeneratedQuest generateQuest({
    required List<LocationMetadata> locations,
    required String difficulty,
    required String gameMode,
    required double centerLatitude,
    required double centerLongitude,
    required double radiusMeters,
    int? seed,
  }) {
    final quest = _generator.generateQuest(
      locations: locations,
      difficulty: difficulty,
      gameMode: gameMode,
      centerLatitude: centerLatitude,
      centerLongitude: centerLongitude,
      radiusMeters: radiusMeters,
      seed: seed ?? DateTime.now().millisecondsSinceEpoch,
    );

    final errors = _validator.validate(quest: quest, locations: locations);

    if (errors.isNotEmpty) {
      throw StateError('Quest validation failed: ${errors.join(', ')}');
    }

    return quest;
  }

  // Save a validated quest as a Firestore draft.
  Future<String> saveQuest({
    required GeneratedQuest quest,
    required List<LocationMetadata> locations,
  }) async {
    final errors = _validator.validate(quest: quest, locations: locations);

    if (errors.isNotEmpty) {
      throw StateError('Cannot save invalid quest: ${errors.join(', ')}');
    }

    final huntId = await _huntService.createHunt(
      title: quest.title,
      description: quest.description,
      difficulty: quest.difficulty,
      gameMode: quest.gameMode,
      boundary: quest.boundary,
    );

    // Save each generated clue.
    for (final clue in quest.clues) {
      await _huntService.addClue(
        huntId: huntId,
        hint: clue.hint,
        order: clue.order,
        latitude: clue.latitude,
        longitude: clue.longitude,
        points: clue.points,
        radiusMeters: clue.radiusMeters,
      );
    }

    return huntId;
  }

  // Publish a saved quest using the existing backend.
  Future<void> publishQuest(String huntId) async {
    await _huntService.publishHunt(huntId);
  }

  // Generate, validate, and save a quest.
  Future<String> generateAndSaveQuest({
    required List<LocationMetadata> locations,
    required String difficulty,
    required String gameMode,
    required double centerLatitude,
    required double centerLongitude,
    required double radiusMeters,
    int? seed,
  }) async {
    final quest = generateQuest(
      locations: locations,
      difficulty: difficulty,
      gameMode: gameMode,
      centerLatitude: centerLatitude,
      centerLongitude: centerLongitude,
      radiusMeters: radiusMeters,
      seed: seed,
    );

    return await saveQuest(quest: quest, locations: locations);
  }
}
