import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/progress_model.dart';
import 'analytics_service.dart';

class ProgressService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final AnalyticsService _analytics = AnalyticsService();

  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );

  // Get current user ID
  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    return user.uid;
  }

  // Generate progress document ID
  String _progressId(String userId, String huntId) {
    return '${userId}_$huntId';
  }

  // Start a hunt using Cloud Functions
  Future<void> startHunt(String huntId) async {
    if (_auth.currentUser == null) {
      throw Exception('User is not logged in');
    }

    final callable = _functions.httpsCallable('startHunt');

    final result = await callable.call({'huntId': huntId});

    final data = Map<String, dynamic>.from(result.data as Map);

    // Record only the first successful start.
    if (data['success'] == true && data['alreadyStarted'] == false) {
      await _analytics.logHuntStarted();
    }
  }

  // Complete a clue using Cloud Functions
  Future<Map<String, dynamic>> completeClue({
    required String huntId,
    required String clueId,
    required double latitude,
    required double longitude,
  }) async {
    if (_auth.currentUser == null) {
      throw Exception('User is not logged in');
    }

    final callable = _functions.httpsCallable('completeClue');

    final result = await callable.call({
      'huntId': huntId,
      'clueId': clueId,
      'latitude': latitude,
      'longitude': longitude,
    });

    final data = Map<String, dynamic>.from(result.data as Map);

    // Do not record duplicate clue completions.
    if (data['success'] == true && data['alreadyCompleted'] == false) {
      final points = (data['pointsEarned'] as num).toInt();

      await _analytics.logClueCompleted(points: points);

      // Record hunt completion only after the final clue.
      if (data['completed'] == true) {
        final score = (data['score'] as num).toInt();

        await _analytics.logHuntCompleted(score: score);
      }
    }

    return data;
  }

  // Get progress for a specific hunt
  Future<ProgressModel?> getProgress(String huntId) async {
    final doc = await _db
        .collection('progress')
        .doc(_progressId(_userId, huntId))
        .get();

    if (!doc.exists) {
      return null;
    }

    return ProgressModel.fromMap(doc.data()!);
  }

  // Listen to real-time progress updates
  Stream<ProgressModel?> getProgressStream(String huntId) {
    return _db
        .collection('progress')
        .doc(_progressId(_userId, huntId))
        .snapshots()
        .map((doc) {
          if (!doc.exists) {
            return null;
          }

          return ProgressModel.fromMap(doc.data()!);
        });
  }

  // Get all progress records for the current user
  Future<List<ProgressModel>> getMyProgress() async {
    final snapshot = await _db
        .collection('progress')
        .where('userId', isEqualTo: _userId)
        .get();

    return snapshot.docs
        .map((doc) => ProgressModel.fromMap(doc.data()))
        .toList();
  }
}
