import 'location_metadata.dart';

class QuestTemplate {
  final String templateId;
  final String title;
  final String description;
  final String category;
  final String hintPattern;

  const QuestTemplate({
    required this.templateId,
    required this.title,
    required this.description,
    required this.category,
    required this.hintPattern,
  });

  // Check if the template matches the location.
  bool matchesLocation(LocationMetadata location) {
    return category == 'any' || category == location.category;
  }

  // Generate a clue using location metadata.
  String generateHint(LocationMetadata location) {
    return hintPattern
        .replaceAll('{name}', location.name)
        .replaceAll('{category}', location.category);
  }
}
