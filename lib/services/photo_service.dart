import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/photo_model.dart';
import 'storage_service.dart';
import 'analytics_service.dart';

class PhotoService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final StorageService _storage = StorageService();
  final AnalyticsService _analytics = AnalyticsService();

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not signed in.');
    }

    return user.uid;
  }

  // Upload a photo and save its information.
  Future<PhotoModel> createPhoto({
    required String huntId,
    required String clueId,
    required Uint8List imageData,
    String overlayType = 'none',
    String contentType = 'image/jpeg',
  }) async {
    final userId = _userId;

    if (huntId.trim().isEmpty || clueId.trim().isEmpty) {
      throw Exception('Hunt ID and clue ID are required.');
    }

    if (overlayType.length > 50) {
      throw Exception('Invalid overlay type.');
    }

    final photoRef = _db.collection('photos').doc();
    final photoId = photoRef.id;

    final storagePath = await _storage.uploadPhoto(
      photoId: photoId,
      imageData: imageData,
      contentType: contentType,
    );

    final photo = PhotoModel(
      photoId: photoId,
      userId: userId,
      huntId: huntId,
      clueId: clueId,
      storagePath: storagePath,
      overlayType: overlayType,
      isPublic: false,
      createdAt: DateTime.now(),
    );

    try {
      await photoRef.set(photo.toMap());
    } catch (error) {
      await _storage.deletePhoto(photoId);
      rethrow;
    }

    // Record successful photo storage.
    await _analytics.logArPhotoSaved();

    return photo;
  }

  // Get a single photo.
  Future<PhotoModel?> getPhoto(String photoId) async {
    final doc = await _db.collection('photos').doc(photoId).get();

    if (!doc.exists) {
      return null;
    }

    return PhotoModel.fromMap(doc.data()!);
  }

  // Get the current user's photos.
  Future<List<PhotoModel>> getMyPhotos() async {
    final snapshot = await _db
        .collection('photos')
        .where('userId', isEqualTo: _userId)
        .get();

    final photos = snapshot.docs
        .map((doc) => PhotoModel.fromMap(doc.data()))
        .toList();

    photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return photos;
  }

  // Get the current user's photos in real time.
  Stream<List<PhotoModel>> getMyPhotosStream() {
    return _db
        .collection('photos')
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .map((snapshot) {
          final photos = snapshot.docs
              .map((doc) => PhotoModel.fromMap(doc.data()))
              .toList();

          photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return photos;
        });
  }

  // Get public photos.
  Future<List<PhotoModel>> getPublicPhotos() async {
    final snapshot = await _db
        .collection('photos')
        .where('isPublic', isEqualTo: true)
        .get();

    final photos = snapshot.docs
        .map((doc) => PhotoModel.fromMap(doc.data()))
        .toList();

    photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return photos;
  }

  // Download photo image data.
  Future<Uint8List> getPhotoData(String photoId) async {
    final photo = await getPhoto(photoId);

    if (photo == null) {
      throw Exception('Photo not found.');
    }

    return _storage.getPhotoData(photo.storagePath);
  }

  // Check photo ownership.
  Future<PhotoModel> _getOwnedPhoto(String photoId) async {
    final userId = _userId;
    final photo = await getPhoto(photoId);

    if (photo == null) {
      throw Exception('Photo not found.');
    }

    if (photo.userId != userId) {
      throw Exception('You do not own this photo.');
    }

    return photo;
  }

  // Update photo visibility.
  Future<void> updatePhotoVisibility({
    required String photoId,
    required bool isPublic,
  }) async {
    await _getOwnedPhoto(photoId);

    final photoRef = _db.collection('photos').doc(photoId);

    if (isPublic) {
      // Update Firestore before making the image public.
      await photoRef.update({'isPublic': true});

      try {
        await _storage.updatePhotoVisibility(photoId: photoId, isPublic: true);
      } catch (error) {
        await photoRef.update({'isPublic': false});

        rethrow;
      }
    } else {
      // Make the actual image private first.
      await _storage.updatePhotoVisibility(photoId: photoId, isPublic: false);

      await photoRef.update({'isPublic': false});
    }
  }

  // Delete the image and its Firestore metadata.
  Future<void> deletePhoto(String photoId) async {
    await _getOwnedPhoto(photoId);

    try {
      await _storage.deletePhoto(photoId);
    } on FirebaseException catch (error) {
      // Continue if the image has already been deleted.
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }

    await _db.collection('photos').doc(photoId).delete();
  }
}
