import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not signed in.');
    }

    return user.uid;
  }

  // Query the current user's notifications.
  Query<Map<String, dynamic>> _myNotificationsQuery() {
    return _db.collection('notifications').where('userId', isEqualTo: _userId);
  }

  // Convert documents and sort by newest first.
  List<NotificationModel> _parseNotifications(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final notifications = snapshot.docs
        .map((doc) => NotificationModel.fromMap(doc.data()))
        .toList();

    notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return notifications;
  }

  // Get all notifications for the current user.
  Future<List<NotificationModel>> getMyNotifications() async {
    final snapshot = await _myNotificationsQuery().get(
      const GetOptions(source: Source.server),
    );

    return _parseNotifications(snapshot);
  }

  // Listen for notification changes in real time.
  Stream<List<NotificationModel>> getMyNotificationsStream() {
    return _myNotificationsQuery().snapshots().map(_parseNotifications);
  }

  // Find a notification within the current user's list.
  Future<NotificationModel?> getNotification(String notificationId) async {
    final notifications = await getMyNotifications();

    for (final notification in notifications) {
      if (notification.notificationId == notificationId) {
        return notification;
      }
    }

    return null;
  }

  // Get the number of unread notifications.
  Future<int> getUnreadCount() async {
    final notifications = await getMyNotifications();

    return notifications.where((item) => !item.isRead).length;
  }

  // Listen for unread notification count changes.
  Stream<int> getUnreadCountStream() {
    return getMyNotificationsStream().map(
      (notifications) => notifications.where((item) => !item.isRead).length,
    );
  }

  // Mark one notification as read.
  Future<void> markAsRead(String notificationId) async {
    final notification = await getNotification(notificationId);

    if (notification == null) {
      throw Exception('Notification not found.');
    }

    await _db.collection('notifications').doc(notificationId).update({
      'isRead': true,
    });
  }

  // Mark all unread notifications as read.
  Future<void> markAllAsRead() async {
    final snapshot = await _myNotificationsQuery().get(
      const GetOptions(source: Source.server),
    );

    final unreadDocs = snapshot.docs
        .where((doc) => doc.data()['isRead'] == false)
        .toList();

    // Use batches of up to 500 writes.
    for (int i = 0; i < unreadDocs.length; i += 500) {
      final batch = _db.batch();

      for (final doc in unreadDocs.skip(i).take(500)) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
    }
  }
}
