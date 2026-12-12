import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/emulator_config.dart';
import '../firebase_options.dart';
import '../services/photo_service.dart';
import '../services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: PhotoTestPage()),
  );
}

class PhotoTestPage extends StatefulWidget {
  const PhotoTestPage({super.key});

  @override
  State<PhotoTestPage> createState() => _PhotoTestPageState();
}

class _PhotoTestPageState extends State<PhotoTestPage> {
  final PhotoService _photoService = PhotoService();
  final StorageService _storageService = StorageService();

  final List<String> _logs = [];

  int _passed = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    runTests();
  }

  void log(String message) {
    debugPrint(message);

    if (mounted) {
      setState(() {
        _logs.add(message);
      });
    }
  }

  void check(String name, bool result) {
    if (result) {
      _passed++;
      log('PASS: $name');
    } else {
      log('FAIL: $name');
    }
  }

  Future<void> runTests() async {
    try {
      final auth = FirebaseAuth.instance;
      final db = FirebaseFirestore.instance;

      await auth.signOut();

      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final credential = await auth.createUserWithEmailAndPassword(
        email: 'photo.$timestamp@example.com',
        password: 'LocalTest123!',
      );

      await credential.user!.getIdToken(true);

      final userId = credential.user!.uid;

      check('T1 - Test account created', auth.currentUser != null);

      // Small PNG image for testing.
      final imageData = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwC'
        'AAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=',
      );

      final photo = await _photoService.createPhoto(
        huntId: 'test-hunt',
        clueId: 'test-clue',
        imageData: imageData,
        overlayType: 'treasure',
        contentType: 'image/png',
      );

      final photoId = photo.photoId;

      log('User ID: $userId');
      log('Photo ID: $photoId');
      log('Storage Path: ${photo.storagePath}');

      final metadata = await _storageService.getPhotoMetadata(
        photo.storagePath,
      );

      check('T2 - Photo uploaded', metadata.size == imageData.length);

      final savedPhoto = await _photoService.getPhoto(photoId);

      check(
        'T3 - Firestore metadata saved',
        savedPhoto != null &&
            savedPhoto.userId == userId &&
            savedPhoto.storagePath == photo.storagePath &&
            savedPhoto.overlayType == 'treasure',
      );

      check(
        'T4 - Photo is private by default',
        savedPhoto?.isPublic == false &&
            metadata.customMetadata?['isPublic'] == 'false',
      );

      final downloadedData = await _photoService.getPhotoData(photoId);

      check(
        'T5 - Downloaded image matches original',
        listEquals(downloadedData, imageData),
      );

      final myPhotos = await _photoService.getMyPhotos();

      check(
        'T6 - My photos retrieved',
        myPhotos.any((item) => item.photoId == photoId),
      );

      await _photoService.updatePhotoVisibility(
        photoId: photoId,
        isPublic: true,
      );

      final publicPhoto = await _photoService.getPhoto(photoId);

      final publicMetadata = await _storageService.getPhotoMetadata(
        photo.storagePath,
      );

      check(
        'T7 - Photo changed to public',
        publicPhoto?.isPublic == true &&
            publicMetadata.customMetadata?['isPublic'] == 'true',
      );

      final publicPhotos = await _photoService.getPublicPhotos();

      check(
        'T8 - Public photo retrieved',
        publicPhotos.any((item) => item.photoId == photoId),
      );

      await _photoService.updatePhotoVisibility(
        photoId: photoId,
        isPublic: false,
      );

      final privatePhoto = await _photoService.getPhoto(photoId);

      final privateMetadata = await _storageService.getPhotoMetadata(
        photo.storagePath,
      );

      final updatedPublicPhotos = await _photoService.getPublicPhotos();

      check(
        'T9 - Photo changed back to private',
        privatePhoto?.isPublic == false &&
            privateMetadata.customMetadata?['isPublic'] == 'false' &&
            !updatedPublicPhotos.any((item) => item.photoId == photoId),
      );

      await _photoService.deletePhoto(photoId);

      bool storageDeleted = false;

      try {
        await FirebaseStorage.instance.ref(photo.storagePath).getMetadata();
      } on FirebaseException catch (error) {
        storageDeleted = error.code == 'object-not-found';
      }

      check('T10 - Storage image deleted', storageDeleted);

      final remainingPhotos = await db
          .collection('photos')
          .where('userId', isEqualTo: userId)
          .get(const GetOptions(source: Source.server));

      check(
        'T11 - Firestore metadata deleted',
        !remainingPhotos.docs.any((doc) => doc.id == photoId),
      );
    } catch (error, stackTrace) {
      log('ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      log('RESULT: $_passed / 11 tests passed');

      if (mounted) {
        setState(() {
          _finished = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Storage Functional Test'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              '$_passed / 11 Tests Passed',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: _passed == 11 ? Colors.green : Colors.blue,
              ),
            ),
            const SizedBox(height: 12),
            if (!_finished) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  final message = _logs[index];

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(
                      message,
                      style: TextStyle(
                        fontSize: 13,
                        color: message.startsWith('PASS')
                            ? Colors.green
                            : message.startsWith('FAIL') ||
                                  message.startsWith('ERROR')
                            ? Colors.red
                            : Colors.black,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
