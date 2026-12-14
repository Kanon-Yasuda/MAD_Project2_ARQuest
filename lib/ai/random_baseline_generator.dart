import 'dart:math';

import '../models/clue_model.dart';
import 'generated_quest.dart';
import 'location_metadata.dart';
import 'quest_generator.dart';

class RandomBaselineGenerator {
  final QuestGenerator _generator = QuestGenerator();

  GeneratedQuest generateQuest({
    required List<LocationMetadata> locations,
    required String difficulty,
    required String gameMode,
    required double centerLatitude,
    required double centerLongitude,
    required double radiusMeters,
    required int seed,
  }) {
    if (!['camera', 'map'].contains(gameMode)) {
      throw ArgumentError('Invalid game mode');
    }

    if (!centerLatitude.isFinite ||
        !centerLongitude.isFinite ||
        centerLatitude < -90 ||
        centerLatitude > 90 ||
        centerLongitude < -180 ||
        centerLongitude > 180 ||
        !radiusMeters.isFinite ||
        radiusMeters <= QuestGenerator.discoveryRadius) {
      throw ArgumentError('Invalid quest boundary');
    }

    final clueCount = _generator.getClueCount(difficulty);
    final points = _generator.getPoints(difficulty);
    final random = Random(seed);

    final candidates = <LocationMetadata>[];
    final usedIds = <String>{};

    // Use the same safety filters as the rule-based generator.
    for (final location in locations) {
      if (!location.isAllowed ||
          location.locationId.trim().isEmpty ||
          location.name.trim().isEmpty) {
        continue;
      }

      final distance = _generator.calculateDistance(
        centerLatitude,
        centerLongitude,
        location.latitude,
        location.longitude,
      );

      if (distance + QuestGenerator.discoveryRadius > radiusMeters) {
        continue;
      }

      if (usedIds.add(location.locationId)) {
        candidates.add(location);
      }
    }

    if (candidates.length < clueCount) {
      throw StateError('Not enough safe locations to generate a quest.');
    }

    // Randomly select locations without distance optimization.
    candidates.shuffle(random);

    final selected = candidates.take(clueCount).toList();

    final clues = <ClueModel>[];

    for (int i = 0; i < selected.length; i++) {
      final location = selected[i];

      // Randomly select an allowed template.
      final matchingTemplates = QuestGenerator.templates
          .where((template) => template.matchesLocation(location))
          .toList();

      final template =
          matchingTemplates[random.nextInt(matchingTemplates.length)];

      clues.add(
        ClueModel(
          clueId: 'baseline_${i + 1}',
          hint: template.generateHint(location),
          order: i + 1,
          latitude: location.latitude,
          longitude: location.longitude,
          points: points,
          radiusMeters: QuestGenerator.discoveryRadius,
        ),
      );
    }

    return GeneratedQuest(
      title: 'Random Treasure Hunt',
      description: 'Explore randomly selected treasure locations.',
      difficulty: difficulty,
      gameMode: gameMode,
      boundary: {
        'latitude': centerLatitude,
        'longitude': centerLongitude,
        'radiusMeters': radiusMeters,
      },
      clues: clues,
      locationIds: selected.map((location) => location.locationId).toList(),
      generationMethod: 'random_baseline',
      seed: seed,
    );
  }
}
