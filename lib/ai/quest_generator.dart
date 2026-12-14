import 'dart:math';

import '../models/clue_model.dart';
import 'location_metadata.dart';
import 'quest_template.dart';
import 'generated_quest.dart';

class QuestGenerator {
  static const double discoveryRadius = 20.0;

  static const List<QuestTemplate> templates = [
    QuestTemplate(
      templateId: 'library',
      title: 'Knowledge Hunt',
      description: 'Discover treasures through knowledge.',
      category: 'library',
      hintPattern: 'Find the hidden treasure near {name}.',
    ),
    QuestTemplate(
      templateId: 'park',
      title: 'Nature Adventure',
      description: 'Explore nature and discover treasures.',
      category: 'park',
      hintPattern: 'Explore {name} to discover your next treasure.',
    ),
    QuestTemplate(
      templateId: 'landmark',
      title: 'Landmark Mystery',
      description: 'Discover treasures near landmarks.',
      category: 'landmark',
      hintPattern: 'Your next treasure is waiting near {name}.',
    ),
    QuestTemplate(
      templateId: 'general',
      title: 'Treasure Adventure',
      description: 'Follow the clues to discover hidden treasures.',
      category: 'any',
      hintPattern: 'Locate {name} to complete your next challenge.',
    ),
  ];

  int getClueCount(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 3;
      case 'medium':
        return 5;
      case 'hard':
        return 7;
      default:
        throw ArgumentError('Invalid difficulty');
    }
  }

  int getPoints(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 50;
      case 'medium':
        return 75;
      case 'hard':
        return 100;
      default:
        throw ArgumentError('Invalid difficulty');
    }
  }

  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371000.0;

    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final safeA = a.clamp(0.0, 1.0).toDouble();

    return earthRadius * 2 * atan2(sqrt(safeA), sqrt(1 - safeA));
  }

  QuestTemplate selectTemplate(LocationMetadata location) {
    for (final template in templates) {
      if (template.category == location.category) {
        return template;
      }
    }

    return templates.last;
  }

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
        radiusMeters <= discoveryRadius) {
      throw ArgumentError('Invalid quest boundary');
    }

    final clueCount = getClueCount(difficulty);
    final points = getPoints(difficulty);
    final random = Random(seed);

    final candidates = <LocationMetadata>[];
    final usedIds = <String>{};

    // Filter unsafe and out-of-bound locations.
    for (final location in locations) {
      if (!location.isAllowed ||
          location.locationId.trim().isEmpty ||
          location.name.trim().isEmpty) {
        continue;
      }

      final distance = calculateDistance(
        centerLatitude,
        centerLongitude,
        location.latitude,
        location.longitude,
      );

      if (distance + discoveryRadius > radiusMeters) {
        continue;
      }

      if (usedIds.add(location.locationId)) {
        candidates.add(location);
      }
    }

    if (candidates.length < clueCount) {
      throw StateError('Not enough safe locations to generate a quest.');
    }

    candidates.shuffle(random);

    final selected = <LocationMetadata>[];

    double currentLatitude = centerLatitude;
    double currentLongitude = centerLongitude;

    // Choose a nearby location for each clue.
    while (selected.length < clueCount) {
      candidates.sort((a, b) {
        final distanceA = calculateDistance(
          currentLatitude,
          currentLongitude,
          a.latitude,
          a.longitude,
        );

        final distanceB = calculateDistance(
          currentLatitude,
          currentLongitude,
          b.latitude,
          b.longitude,
        );

        return distanceA.compareTo(distanceB);
      });

      // Select from the three nearest candidates.
      final choiceCount = min(3, candidates.length);
      final index = random.nextInt(choiceCount);

      final location = candidates.removeAt(index);

      selected.add(location);

      currentLatitude = location.latitude;
      currentLongitude = location.longitude;
    }

    final clues = <ClueModel>[];

    for (int i = 0; i < selected.length; i++) {
      final location = selected[i];
      final template = selectTemplate(location);

      clues.add(
        ClueModel(
          clueId: 'generated_${i + 1}',
          hint: template.generateHint(location),
          order: i + 1,
          latitude: location.latitude,
          longitude: location.longitude,
          points: points,
          radiusMeters: discoveryRadius,
        ),
      );
    }

    final titleTemplate = selectTemplate(selected.first);

    return GeneratedQuest(
      title: titleTemplate.title,
      description: titleTemplate.description,
      difficulty: difficulty,
      gameMode: gameMode,
      boundary: {
        'latitude': centerLatitude,
        'longitude': centerLongitude,
        'radiusMeters': radiusMeters,
      },
      clues: clues,
      locationIds: selected.map((location) => location.locationId).toList(),
      generationMethod: 'rule_based',
      seed: seed,
    );
  }
}
