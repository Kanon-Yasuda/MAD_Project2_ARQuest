import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/hunt_model.dart';
import '../models/clue_model.dart';

class HuntService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Create a new hunt
  Future<String> createHunt({
    required String title,
    required String description,
    required String difficulty,
    required String gameMode,
    required Map<String, dynamic> boundary,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('User must be logged in');
    }

    if (title.trim().isEmpty || description.trim().isEmpty) {
      throw Exception('Title and description are required');
    }

    if (!['easy', 'medium', 'hard'].contains(difficulty)) {
      throw Exception('Invalid difficulty');
    }

    if (!['camera', 'map'].contains(gameMode)) {
      throw Exception('Invalid game mode');
    }

    final doc = _db.collection('hunts').doc();

    final hunt = HuntModel(
      huntId: doc.id,
      title: title.trim(),
      description: description.trim(),
      ownerId: user.uid,
      difficulty: difficulty,
      gameMode: gameMode,
      isPublished: false,
      createdAt: DateTime.now(),
      boundary: boundary,
    );

    await doc.set(hunt.toMap());

    return doc.id;
  }

  // Get a hunt by ID
  Future<HuntModel?> getHunt(String huntId) async {
    final doc = await _db.collection('hunts').doc(huntId).get();

    if (doc.exists && doc.data() != null) {
      return HuntModel.fromMap(doc.data()!);
    }

    return null;
  }

  // Get hunts created by the current user
  Stream<List<HuntModel>> getMyHunts() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('User must be logged in');
    }

    return _db
        .collection('hunts')
        .where('ownerId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => HuntModel.fromMap(doc.data()))
              .toList();
        });
  }

  // Get published hunts
  Stream<List<HuntModel>> getPublishedHunts() {
    return _db
        .collection('hunts')
        .where('isPublished', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => HuntModel.fromMap(doc.data()))
              .toList();
        });
  }

  // Update hunt information
  Future<void> updateHunt({
    required String huntId,
    required String title,
    required String description,
  }) async {
    if (title.trim().isEmpty || description.trim().isEmpty) {
      throw Exception('Title and description are required');
    }

    await _db.collection('hunts').doc(huntId).update({
      'title': title.trim(),
      'description': description.trim(),
    });
  }

  // Add a clue to a hunt
  Future<String> addClue({
    required String huntId,
    required String hint,
    required int order,
    required double latitude,
    required double longitude,
    int points = 100,
    double radiusMeters = 20.0,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final hunt = await getHunt(huntId);

    if (user == null || hunt == null || hunt.ownerId != user.uid) {
      throw Exception('Only the hunt owner can add clues');
    }

    if (hunt.isPublished) {
      throw Exception('Cannot add clues to a published hunt');
    }

    if (hint.trim().isEmpty || order < 1) {
      throw Exception('Invalid hint or order');
    }

    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw Exception('Invalid location');
    }

    if (points <= 0 || !radiusMeters.isFinite || radiusMeters <= 0) {
      throw Exception('Invalid points or radius');
    }

    final clues = _db.collection('hunts').doc(huntId).collection('clues');

    final existing = await clues.where('order', isEqualTo: order).get();

    if (existing.docs.isNotEmpty) {
      throw Exception('Clue order already exists');
    }

    final doc = clues.doc();

    final clue = ClueModel(
      clueId: doc.id,
      hint: hint.trim(),
      order: order,
      latitude: latitude,
      longitude: longitude,
      points: points,
      radiusMeters: radiusMeters,
    );

    await doc.set(clue.toMap());

    return doc.id;
  }

  // Get clues in the correct order
  Future<List<ClueModel>> getClues(String huntId) async {
    final snapshot = await _db
        .collection('hunts')
        .doc(huntId)
        .collection('clues')
        .orderBy('order')
        .get();

    return snapshot.docs.map((doc) => ClueModel.fromMap(doc.data())).toList();
  }

  // Listen to clue updates in realtime
  Stream<List<ClueModel>> getCluesStream(String huntId) {
    return _db
        .collection('hunts')
        .doc(huntId)
        .collection('clues')
        .orderBy('order')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => ClueModel.fromMap(doc.data()))
              .toList();
        });
  }

  // Calculate distance between two GPS locations
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371000.0;

    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final safeA = a.clamp(0.0, 1.0).toDouble();

    final c = 2 * atan2(sqrt(safeA), sqrt(1 - safeA));

    return earthRadius * c;
  }

  // Validate and publish a hunt
  Future<void> publishHunt(String huntId) async {
    final user = FirebaseAuth.instance.currentUser;
    final hunt = await getHunt(huntId);

    if (user == null || hunt == null || hunt.ownerId != user.uid) {
      throw Exception('Only the owner can publish this hunt');
    }

    if (hunt.isPublished) {
      return;
    }

    final clues = await getClues(huntId);

    if (clues.isEmpty) {
      throw Exception('At least one clue is required');
    }

    final latitude = hunt.boundary['latitude'];
    final longitude = hunt.boundary['longitude'];
    final radius = hunt.boundary['radiusMeters'];

    if (latitude is! num ||
        longitude is! num ||
        radius is! num ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        !radius.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        radius <= 0) {
      throw Exception('Invalid hunt boundary');
    }

    for (int i = 0; i < clues.length; i++) {
      final clue = clues[i];

      if (clue.order != i + 1) {
        throw Exception('Invalid clue order');
      }

      final distance = calculateDistance(
        latitude.toDouble(),
        longitude.toDouble(),
        clue.latitude,
        clue.longitude,
      );

      if (!distance.isFinite || distance + clue.radiusMeters > radius) {
        throw Exception('Clue is outside the hunt boundary');
      }
    }

    await _db.collection('hunts').doc(huntId).update({'isPublished': true});
  }
}
