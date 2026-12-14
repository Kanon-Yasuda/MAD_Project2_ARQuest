import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/device_model.dart';

class DeviceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not signed in.');
    }

    return user.uid;
  }

  void _validateInstallationId(String installationId) {
    if (installationId.trim().isEmpty ||
        installationId.contains('/') ||
        installationId == '.' ||
        installationId == '..' ||
        installationId.length > 128) {
      throw Exception('Invalid installation ID.');
    }
  }

  CollectionReference<Map<String, dynamic>> get _devices {
    return _db.collection('devices');
  }

  // Register a device through Cloud Functions.
  Future<Map<String, dynamic>> registerDevice({
    required String installationId,
    String platform = 'android',
  }) async {
    if (_auth.currentUser == null) {
      throw Exception('User is not signed in.');
    }

    _validateInstallationId(installationId);

    if (!['android', 'ios'].contains(platform)) {
      throw Exception('Invalid device platform.');
    }

    final result = await _functions.httpsCallable('registerDevice').call({
      'installationId': installationId,
      'platform': platform,
    });

    return Map<String, dynamic>.from(result.data as Map);
  }

  // Get all devices belonging to the current user.
  Future<List<DeviceModel>> getMyDevices() async {
    final snapshot = await _devices
        .where('userId', isEqualTo: _userId)
        .get(const GetOptions(source: Source.server));

    return snapshot.docs.map((doc) => DeviceModel.fromMap(doc.data())).toList();
  }

  // Listen for changes to registered devices.
  Stream<List<DeviceModel>> getMyDevicesStream() {
    return _devices
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => DeviceModel.fromMap(doc.data()))
              .toList(),
        );
  }

  // Find a device belonging to the current user.
  Future<DeviceModel?> getDevice(String installationId) async {
    _validateInstallationId(installationId);

    final devices = await getMyDevices();

    for (final device in devices) {
      if (device.installationId == installationId) {
        return device;
      }
    }

    return null;
  }

  // Enable or disable device notifications.
  Future<void> setDeviceEnabled({
    required String installationId,
    required bool enabled,
  }) async {
    final device = await getDevice(installationId);

    if (device == null) {
      throw Exception('Device not found.');
    }

    await _devices.doc(installationId).update({
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Remove a device from the current account.
  Future<void> removeDevice(String installationId) async {
    final device = await getDevice(installationId);

    if (device == null) {
      return;
    }

    await _devices.doc(installationId).delete();
  }
}
