import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class CrashlyticsService {
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  // Initialize automatic crash reporting.
  Future<void> initialize() async {
    await _crashlytics.setCrashlyticsCollectionEnabled(true);

    // Capture Flutter framework errors.
    FlutterError.onError = (details) {
      _crashlytics.recordFlutterFatalError(details);
    };

    // Capture uncaught asynchronous errors.
    PlatformDispatcher.instance.onError = (error, stack) {
      _crashlytics.recordError(error, stack, fatal: true);

      return true;
    };

    debugPrint('Crashlytics initialized successfully');
  }

  // Record a non-fatal error.
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) async {
    await _crashlytics.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: false,
    );
  }

  // Add a diagnostic log.
  Future<void> log(String message) async {
    await _crashlytics.log(message);
  }

  // Add diagnostic information.
  Future<void> setCustomKey(String key, Object value) async {
    await _crashlytics.setCustomKey(key, value);
  }

  // Check whether crash reporting is enabled.
  bool get isCollectionEnabled => _crashlytics.isCrashlyticsCollectionEnabled;

  // Force a crash for testing only.
  void forceCrash() {
    if (kDebugMode) {
      _crashlytics.crash();
    }
  }
}
