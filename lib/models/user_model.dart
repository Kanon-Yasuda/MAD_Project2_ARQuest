class UserModel {
  final String userId;
  final String username;
  final String email;
  final int totalPoints;
  final Map<String, dynamic> preferences;

  UserModel({
    required this.userId,
    required this.username,
    required this.email,
    this.totalPoints = 0,
    this.preferences = const {},
  });

  // Convert user data to Firestore format
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'email': email,
      'totalPoints': totalPoints,
      'preferences': preferences,
    };
  }

  // Convert Firestore data to a UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      totalPoints: map['totalPoints'] ?? 0,
      preferences: Map<String, dynamic>.from(map['preferences'] ?? {}),
    );
  }
}
