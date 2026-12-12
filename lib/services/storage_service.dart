import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const int maxFileSize = 5 * 1024 * 1024;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not signed in.');
    }

    return user.uid;
  }

  // Create a storage path for a photo.
  String _photoPath(String photoId) {
    if (photoId.isEmpty || photoId.contains('/')) {
      throw Exception('Invalid photo ID.');
    }

    return 'ar_photos/$_userId/$photoId';
  }

  // Upload a private photo.
  Future<String> uploadPhoto({
    required String photoId,
    required Uint8List imageData,
    String contentType = 'image/jpeg',
  }) async {
    if (imageData.isEmpty) {
      throw Exception('Image is empty.');
    }

    if (imageData.lengthInBytes > maxFileSize) {
      throw Exception('Image must be 5 MB or smaller.');
    }

    if (contentType != 'image/jpeg' && contentType != 'image/png') {
      throw Exception('Only JPEG and PNG are supported.');
    }

    final path = _photoPath(photoId);
    final ref = _storage.ref(path);

    await ref.putData(
      imageData,
      SettableMetadata(
        contentType: contentType,
        customMetadata: {'isPublic': 'false'},
      ),
    );

    return path;
  }

  // Download photo data.
  Future<Uint8List> getPhotoData(String storagePath) async {
    final data = await _storage.ref(storagePath).getData(maxFileSize);

    if (data == null) {
      throw Exception('Unable to download photo.');
    }

    return data;
  }

  // Update photo visibility.
  Future<void> updatePhotoVisibility({
    required String photoId,
    required bool isPublic,
  }) async {
    final ref = _storage.ref(_photoPath(photoId));

    await ref.updateMetadata(
      SettableMetadata(customMetadata: {'isPublic': isPublic.toString()}),
    );
  }

  // Delete a photo.
  Future<void> deletePhoto(String photoId) async {
    await _storage.ref(_photoPath(photoId)).delete();
  }

  // Get photo metadata.
  Future<FullMetadata> getPhotoMetadata(String storagePath) async {
    return await _storage.ref(storagePath).getMetadata();
  }
}
