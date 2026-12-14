import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  // Record an event without interrupting the game.
  Future<void> _logEvent(String name, [Map<String, Object>? parameters]) async {
    try {
      await _analytics.logEvent(name: name, parameters: parameters);

      debugPrint('Analytics event: $name');
    } catch (error) {
      debugPrint('Analytics event failed: $name');
    }
  }

  // User authentication
  Future<void> logSignUp(String method) async {
    await _logEvent('sign_up', {'method': method});
  }

  Future<void> logLogin(String method) async {
    await _logEvent('login', {'method': method});
  }

  // Hunt management
  Future<void> logHuntCreated({
    required String difficulty,
    required String gameMode,
  }) async {
    await _logEvent('hunt_created', {
      'difficulty': difficulty,
      'game_mode': gameMode,
    });
  }

  Future<void> logHuntPublished() async {
    await _logEvent('hunt_published');
  }

  // Game progress
  Future<void> logHuntStarted() async {
    await _logEvent('hunt_started');
  }

  Future<void> logClueCompleted({required int points}) async {
    await _logEvent('clue_completed', {'points': points});
  }

  Future<void> logHuntCompleted({required int score}) async {
    await _logEvent('hunt_completed', {'score': score});
  }

  // AI quest generation
  Future<void> logAiQuestGenerated({
    required String difficulty,
    required String gameMode,
    required int clueCount,
  }) async {
    await _logEvent('ai_quest_generated', {
      'difficulty': difficulty,
      'game_mode': gameMode,
      'clue_count': clueCount,
    });
  }

  // Game mode selection
  Future<void> logGameModeSelected(String gameMode) async {
    await _logEvent('game_mode_selected', {'game_mode': gameMode});
  }

  // AR photo
  Future<void> logArPhotoSaved() async {
    await _logEvent('ar_photo_saved');
  }

  // Leaderboard
  Future<void> logLeaderboardViewed() async {
    await _logEvent('leaderboard_viewed');
  }
}
