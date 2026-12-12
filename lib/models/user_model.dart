class UserModel {
  final String userId;
  final String username;
  final String email;
  final int totalPoints;
  final int completedHunts;
  final Map<String, dynamic> preferences;

  UserModel({
    required this.userId,
    required this.username,
    required this.email,
    this.totalPoints = 0,
    this.completedHunts = 0,
    this.preferences = const {},
  });

  // Convert UserModel to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'email': email,
      'totalPoints': totalPoints,
      'preferences': preferences,
    };
  }

  // Convert Firestore data to UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      userId: map['userId'] as String,
      username: map['username'] as String,
      email: map['email'] as String,
      totalPoints: map['totalPoints'] as int? ?? 0,
      completedHunts: map['completedHunts'] as int? ?? 0,
      preferences: Map<String, dynamic>.from(map['preferences'] ?? {}),
    );
  }

  // Check leaderboard privacy preference
  bool get showOnLeaderboard {
    return preferences['showOnLeaderboard'] == true;
  }
}
