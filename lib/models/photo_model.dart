import 'package:cloud_firestore/cloud_firestore.dart';

class PhotoModel {
  final String photoId;
  final String userId;
  final String huntId;
  final String clueId;
  final String storagePath;
  final String overlayType;
  final bool isPublic;
  final DateTime createdAt;

  PhotoModel({
    required this.photoId,
    required this.userId,
    required this.huntId,
    required this.clueId,
    required this.storagePath,
    required this.overlayType,
    this.isPublic = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'photoId': photoId,
      'userId': userId,
      'huntId': huntId,
      'clueId': clueId,
      'storagePath': storagePath,
      'overlayType': overlayType,
      'isPublic': isPublic,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory PhotoModel.fromMap(Map<String, dynamic> map) {
    return PhotoModel(
      photoId: map['photoId'] as String,
      userId: map['userId'] as String,
      huntId: map['huntId'] as String,
      clueId: map['clueId'] as String,
      storagePath: map['storagePath'] as String,
      overlayType: map['overlayType'] as String,
      isPublic: map['isPublic'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}
