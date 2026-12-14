import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String notificationId;
  final String userId;
  final String huntId;
  final String type;
  final String title;
  final String body;
  final int score;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.notificationId,
    required this.userId,
    required this.huntId,
    required this.type,
    required this.title,
    required this.body,
    required this.score,
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'notificationId': notificationId,
      'userId': userId,
      'huntId': huntId,
      'type': type,
      'title': title,
      'body': body,
      'score': score,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      notificationId: map['notificationId'] as String,
      userId: map['userId'] as String,
      huntId: map['huntId'] as String,
      type: map['type'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      score: map['score'] as int? ?? 0,
      isRead: map['isRead'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}
