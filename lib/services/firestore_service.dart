import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Create a new user profile
  Future<void> createUser(UserModel user) async {
    final ref = _db.collection('users').doc(user.userId);

    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(ref);

      if (!doc.exists) {
        transaction.set(ref, user.toMap());
      }
    });
  }

  // Get user information
  Future<UserModel?> getUser(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();

    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!);
    }

    return null;
  }

  // Update username
  Future<void> updateUsername(String userId, String username) async {
    await _db.collection('users').doc(userId).update({'username': username});
  }

  // Update user preferences
  Future<void> updatePreferences(
    String userId,
    Map<String, dynamic> preferences,
  ) async {
    await _db.collection('users').doc(userId).update({
      'preferences': preferences,
    });
  }

  // Update leaderboard privacy preference
  Future<void> updateLeaderboardPreference(
    String userId,
    bool showOnLeaderboard,
  ) async {
    await _db.collection('users').doc(userId).update({
      'preferences.showOnLeaderboard': showOnLeaderboard,
    });
  }

  // Listen to user profile changes
  Stream<UserModel?> getUserStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }

      return null;
    });
  }
}
