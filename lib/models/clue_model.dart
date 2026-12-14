class ClueModel {
  final String clueId;
  final String hint;
  final int order;
  final double latitude;
  final double longitude;
  final int points;
  final double radiusMeters;

  ClueModel({
    required this.clueId,
    required this.hint,
    required this.order,
    required this.latitude,
    required this.longitude,
    this.points = 100,
    this.radiusMeters = 20.0,
  });

  // Convert ClueModel to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'clueId': clueId,
      'hint': hint,
      'order': order,
      'latitude': latitude,
      'longitude': longitude,
      'points': points,
      'radiusMeters': radiusMeters,
    };
  }

  // Convert Firestore data to ClueModel
  factory ClueModel.fromMap(Map<String, dynamic> map) {
    return ClueModel(
      clueId: map['clueId'] as String,
      hint: map['hint'] as String,
      order: map['order'] as int,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      points: map['points'] as int,
      radiusMeters: (map['radiusMeters'] as num).toDouble(),
    );
  }
}
