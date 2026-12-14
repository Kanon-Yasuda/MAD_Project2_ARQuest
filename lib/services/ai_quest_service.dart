import 'dart:async';

import '../ai/generated_quest.dart';
import '../ai/location_metadata.dart';
import '../ai/quest_generator.dart';
import '../ai/quest_validator.dart';
import 'hunt_service.dart';
import 'remote_config_service.dart';
import 'analytics_service.dart';

class AiQuestService {
  final QuestGenerator _generator = QuestGenerator();
  final QuestValidator _validator = QuestValidator();
  final HuntService _huntService = HuntService();
  final AnalyticsService _analytics = AnalyticsService();

  final RemoteConfigService? remoteConfig;

  AiQuestService({this.remoteConfig});

  // Check Remote Config feature availability.
  void _checkAvailability(String gameMode) {
    final config = remoteConfig;

    if (config == null) {
      return;
    }

    if (config.maintenanceMode) {
      throw StateError('ARQuest is currently under maintenance.');
    }

    if (!config.canGenerateAiQuest) {
      throw StateError('AI quest generation is currently disabled.');
    }

    if (!config.isGameModeEnabled(gameMode)) {
      throw StateError('$gameMode mode is currently disabled.');
    }
  }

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
    _checkAvailability(gameMode);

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

    // Record successful AI quest generation.
    unawaited(
      _analytics.logAiQuestGenerated(
        difficulty: quest.difficulty,
        gameMode: quest.gameMode,
        clueCount: quest.clues.length,
      ),
    );

    return quest;
  }

  // Save a validated quest as a Firestore draft.
  Future<String> saveQuest({
    required GeneratedQuest quest,
    required List<LocationMetadata> locations,
  }) async {
    _checkAvailability(quest.gameMode);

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

  // Publish a saved quest.
  Future<void> publishQuest(String huntId) async {
    final hunt = await _huntService.getHunt(huntId);

    if (hunt == null) {
      throw StateError('Hunt not found.');
    }

    _checkAvailability(hunt.gameMode);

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
