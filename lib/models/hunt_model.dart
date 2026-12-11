import 'package:cloud_firestore/cloud_firestore.dart';

class HuntModel {
  final String huntId;
  final String title;
  final String description;
  final String ownerId;
  final String difficulty;
  final String gameMode;
  final bool isPublished;
  final DateTime createdAt;
  final Map<String, dynamic> boundary;

  HuntModel({
    required this.huntId,
    required this.title,
    required this.description,
    required this.ownerId,
    required this.difficulty,
    required this.gameMode,
    this.isPublished = false,
    required this.createdAt,
    required this.boundary,
  });

  // Convert HuntModel to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'huntId': huntId,
      'title': title,
      'description': description,
      'ownerId': ownerId,
      'difficulty': difficulty,
      'gameMode': gameMode,
      'isPublished': isPublished,
      'createdAt': Timestamp.fromDate(createdAt),
      'boundary': boundary,
    };
  }

  // Convert Firestore data to HuntModel
  factory HuntModel.fromMap(Map<String, dynamic> map) {
    return HuntModel(
      huntId: map['huntId'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      ownerId: map['ownerId'] as String,
      difficulty: map['difficulty'] as String,
      gameMode: map['gameMode'] as String,
      isPublished: map['isPublished'] as bool,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      boundary: Map<String, dynamic>.from(map['boundary'] as Map),
    );
  }
}
