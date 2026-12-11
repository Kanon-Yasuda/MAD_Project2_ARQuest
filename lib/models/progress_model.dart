import 'package:cloud_firestore/cloud_firestore.dart';

class ProgressModel {
  final String userId;
  final String huntId;
  final List<String> completedClues;
  final int score;
  final bool completed;
  final DateTime startedAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  ProgressModel({
    required this.userId,
    required this.huntId,
    this.completedClues = const [],
    this.score = 0,
    this.completed = false,
    required this.startedAt,
    required this.updatedAt,
    this.completedAt,
  });

  // Convert model to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'huntId': huntId,
      'completedClues': completedClues,
      'score': score,
      'completed': completed,
      'startedAt': Timestamp.fromDate(startedAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'completedAt': completedAt == null
          ? null
          : Timestamp.fromDate(completedAt!),
    };
  }

  // Convert Firestore data to model
  factory ProgressModel.fromMap(Map<String, dynamic> map) {
    return ProgressModel(
      userId: map['userId'] as String,
      huntId: map['huntId'] as String,
      completedClues: List<String>.from(map['completedClues'] ?? []),
      score: map['score'] as int? ?? 0,
      completed: map['completed'] as bool? ?? false,
      startedAt: (map['startedAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
    );
  }
}
