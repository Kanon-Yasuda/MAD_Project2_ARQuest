import 'package:cloud_firestore/cloud_firestore.dart';

class DeviceModel {
  final String installationId;
  final String userId;
  final String platform;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  DeviceModel({
    required this.installationId,
    required this.userId,
    required this.platform,
    this.enabled = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'installationId': installationId,
      'userId': userId,
      'platform': platform,
      'enabled': enabled,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory DeviceModel.fromMap(Map<String, dynamic> map) {
    return DeviceModel(
      installationId: map['installationId'] as String,
      userId: map['userId'] as String,
      platform: map['platform'] as String,
      enabled: map['enabled'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }
}
