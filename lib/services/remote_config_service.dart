import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  // Default values for offline use.
  static const Map<String, dynamic> defaultValues = {
    'ai_quest_enabled': true,
    'camera_mode_enabled': true,
    'map_mode_enabled': true,
    'maintenance_mode': false,
  };

  // Initialize Remote Config.
  Future<void> initialize() async {
    await _remoteConfig.setDefaults(defaultValues);

    await _remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: kDebugMode
            ? Duration.zero
            : const Duration(hours: 1),
      ),
    );

    await refresh();
  }

  // Fetch and activate the latest configuration.
  Future<bool> refresh() async {
    try {
      final updated = await _remoteConfig.fetchAndActivate();

      debugPrint('Remote Config fetched: $updated');

      return updated;
    } catch (error) {
      debugPrint('Remote Config fetch failed: $error');
      debugPrint('Using cached or default values.');

      return false;
    }
  }

  // Feature flags.
  bool get aiQuestEnabled => _remoteConfig.getBool('ai_quest_enabled');

  bool get cameraModeEnabled => _remoteConfig.getBool('camera_mode_enabled');

  bool get mapModeEnabled => _remoteConfig.getBool('map_mode_enabled');

  bool get maintenanceMode => _remoteConfig.getBool('maintenance_mode');

  // Check whether a game mode is available.
  bool isGameModeEnabled(String gameMode) {
    if (maintenanceMode) {
      return false;
    }

    switch (gameMode) {
      case 'camera':
        return cameraModeEnabled;
      case 'map':
        return mapModeEnabled;
      default:
        return false;
    }
  }

  // Check whether AI generation is available.
  bool get canGenerateAiQuest => aiQuestEnabled && !maintenanceMode;

  // Listen for real-time configuration updates.
  Stream<Set<String>> getConfigUpdates() {
    return _remoteConfig.onConfigUpdated.asyncMap((event) async {
      await _remoteConfig.activate();

      debugPrint('Remote Config updated: ${event.updatedKeys}');

      return event.updatedKeys;
    });
  }

  // Return current configuration values.
  Map<String, bool> getCurrentConfig() {
    return {
      'ai_quest_enabled': aiQuestEnabled,
      'camera_mode_enabled': cameraModeEnabled,
      'map_mode_enabled': mapModeEnabled,
      'maintenance_mode': maintenanceMode,
    };
  }

  // Information for debugging and testing.
  DateTime get lastFetchTime => _remoteConfig.lastFetchTime;

  RemoteConfigFetchStatus get lastFetchStatus => _remoteConfig.lastFetchStatus;
}
