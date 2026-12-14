import 'generated_quest.dart';
import 'location_metadata.dart';
import 'quest_generator.dart';

class QuestValidator {
  final QuestGenerator _generator = QuestGenerator();

  // Return validation errors.
  // An empty list means the quest passed validation.
  List<String> validate({
    required GeneratedQuest quest,
    required List<LocationMetadata> locations,
  }) {
    final errors = <String>[];

    if (!['easy', 'medium', 'hard'].contains(quest.difficulty)) {
      errors.add('Invalid difficulty.');
      return errors;
    }

    if (!['camera', 'map'].contains(quest.gameMode)) {
      errors.add('Invalid game mode.');
    }

    if (quest.title.trim().isEmpty || quest.description.trim().isEmpty) {
      errors.add('Missing title or description.');
    }

    final expectedCount = _generator.getClueCount(quest.difficulty);

    final expectedPoints = _generator.getPoints(quest.difficulty);

    if (quest.clueCount != expectedCount) {
      errors.add('Incorrect number of clues.');
    }

    if (quest.clueCount > 10) {
      errors.add('Too many clues.');
    }

    if (quest.locationIds.length != quest.clueCount) {
      errors.add('Location and clue counts do not match.');
      return errors;
    }

    if (quest.totalPoints > 1000) {
      errors.add('Total points exceed the limit.');
    }

    final latitude = quest.boundary['latitude'];
    final longitude = quest.boundary['longitude'];
    final radius = quest.boundary['radiusMeters'];

    if (latitude is! num ||
        longitude is! num ||
        radius is! num ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        !radius.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        radius <= QuestGenerator.discoveryRadius) {
      errors.add('Invalid quest boundary.');
      return errors;
    }

    final usedLocations = <String>{};
    final usedCoordinates = <String>{};

    for (int i = 0; i < quest.clues.length; i++) {
      final clue = quest.clues[i];
      final locationId = quest.locationIds[i];

      // Check clue order.
      if (clue.order != i + 1) {
        errors.add('Incorrect clue order: ${i + 1}.');
      }

      // Check clue content.
      if (clue.hint.trim().isEmpty) {
        errors.add('Empty clue hint: ${i + 1}.');
      }

      // Check points.
      if (clue.points != expectedPoints ||
          clue.points < 1 ||
          clue.points > 100) {
        errors.add('Invalid clue points: ${i + 1}.');
      }

      // Check GPS coordinates.
      if (!clue.latitude.isFinite ||
          !clue.longitude.isFinite ||
          clue.latitude < -90 ||
          clue.latitude > 90 ||
          clue.longitude < -180 ||
          clue.longitude > 180) {
        errors.add('Invalid coordinates: ${i + 1}.');
        continue;
      }

      // Check discovery radius.
      if (!clue.radiusMeters.isFinite ||
          clue.radiusMeters != QuestGenerator.discoveryRadius) {
        errors.add('Invalid discovery radius.');
        continue;
      }

      // Prevent duplicate locations.
      if (!usedLocations.add(locationId)) {
        errors.add('Duplicate location: $locationId.');
      }

      // Prevent identical coordinates.
      final coordinateKey = '${clue.latitude},${clue.longitude}';

      if (!usedCoordinates.add(coordinateKey)) {
        errors.add('Duplicate clue coordinates.');
      }

      // Find the original location metadata.
      final matchingLocations = locations
          .where((location) => location.locationId == locationId)
          .toList();

      if (matchingLocations.length != 1) {
        errors.add('Missing or ambiguous location: $locationId.');
        continue;
      }

      final location = matchingLocations.first;

      // Reject prohibited or unverified locations.
      if (!location.isAllowed) {
        errors.add('Unsafe location: ${location.name}.');
      }

      // Check coordinates against location metadata.
      if (clue.latitude != location.latitude ||
          clue.longitude != location.longitude) {
        errors.add('Location coordinates do not match.');
      }

      // Check that the hint matches an allowed template.
      final validHint = QuestGenerator.templates.any(
        (template) =>
            template.matchesLocation(location) &&
            template.generateHint(location) == clue.hint,
      );

      if (!validHint) {
        errors.add('Invalid clue template: ${i + 1}.');
      }

      // Check the quest boundary.
      final distance = _generator.calculateDistance(
        latitude.toDouble(),
        longitude.toDouble(),
        clue.latitude,
        clue.longitude,
      );

      if (distance + clue.radiusMeters > radius) {
        errors.add('Clue is outside the quest boundary.');
      }
    }

    return errors;
  }

  // Check whether a quest passes all validation rules.
  bool isValid({
    required GeneratedQuest quest,
    required List<LocationMetadata> locations,
  }) {
    return validate(quest: quest, locations: locations).isEmpty;
  }

  // Estimate the total straight-line travel distance.
  double calculateRouteDistance(GeneratedQuest quest) {
    double latitude = (quest.boundary['latitude'] as num).toDouble();

    double longitude = (quest.boundary['longitude'] as num).toDouble();

    double totalDistance = 0;

    for (final clue in quest.clues) {
      totalDistance += _generator.calculateDistance(
        latitude,
        longitude,
        clue.latitude,
        clue.longitude,
      );

      latitude = clue.latitude;
      longitude = clue.longitude;
    }

    return totalDistance;
  }
}
