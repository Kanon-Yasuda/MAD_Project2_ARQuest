import 'package:firebase_messaging/firebase_messaging.dart';

class FcmService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Check whether FCM is supported.
  Future<bool> isSupported() async {
    return await _messaging.isSupported();
  }

  // Request notification permission.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // Check the current permission status.
  Future<AuthorizationStatus> getPermissionStatus() async {
    final settings = await _messaging.getNotificationSettings();

    return settings.authorizationStatus;
  }

  // Register the app instance with FCM.
  Future<void> register() async {
    await _messaging.register();
  }

  // Receive the Firebase Installation ID.
  Stream<String> getRegisteredStream() {
    return _messaging.onRegistered;
  }

  // Unregister the app instance from FCM.
  Future<void> unregister() async {
    await _messaging.unregister();
  }

  // Listen for unregistration events.
  Stream<String> getUnregisteredStream() {
    return _messaging.onUnregistered;
  }

  // Listen for messages while the app is open.
  Stream<RemoteMessage> getForegroundMessageStream() {
    return FirebaseMessaging.onMessage;
  }

  // Listen for notification taps from the background.
  Stream<RemoteMessage> getNotificationOpenedStream() {
    return FirebaseMessaging.onMessageOpenedApp;
  }

  // Get the notification that launched the app.
  Future<RemoteMessage?> getInitialMessage() async {
    return await _messaging.getInitialMessage();
  }
}
