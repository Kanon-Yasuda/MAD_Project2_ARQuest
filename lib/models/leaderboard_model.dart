import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardModel {
  final String userId;
  final String username;
  final int totalPoints;
  final int completedHunts;
  final DateTime? updatedAt;

  LeaderboardModel({
    required this.userId,
    required this.username,
    this.totalPoints = 0,
    this.completedHunts = 0,
    this.updatedAt,
  });

  // Convert model to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'totalPoints': totalPoints,
      'completedHunts': completedHunts,
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  // Convert Firestore data to LeaderboardModel
  factory LeaderboardModel.fromMap(Map<String, dynamic> map) {
    return LeaderboardModel(
      userId: map['userId'] as String,
      username: map['username'] as String,
      totalPoints: map['totalPoints'] as int? ?? 0,
      completedHunts: map['completedHunts'] as int? ?? 0,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
