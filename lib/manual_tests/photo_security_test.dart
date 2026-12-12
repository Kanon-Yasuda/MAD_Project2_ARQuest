import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../config/emulator_config.dart';
import '../firebase_options.dart';
import '../services/photo_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EmulatorConfig.connect();

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PhotoSecurityTestPage(),
    ),
  );
}

class PhotoSecurityTestPage extends StatefulWidget {
  const PhotoSecurityTestPage({super.key});

  @override
  State<PhotoSecurityTestPage> createState() => _PhotoSecurityTestPageState();
}

class _PhotoSecurityTestPageState extends State<PhotoSecurityTestPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final PhotoService _photoService = PhotoService();

  final List<String> _logs = [];

  int _passed = 0;
  bool _finished = false;

  static const String password = 'LocalTest123!';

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

  Future<void> expectDenied(String name, Future<void> Function() action) async {
    try {
      await action();
      check(name, false);
    } on FirebaseException catch (error) {
      final denied =
          error.code == 'permission-denied' ||
          error.code == 'unauthorized' ||
          error.code == 'unauthenticated';

      check(name, denied);

      if (!denied) {
        log('Unexpected error: ${error.code}');
      }
    } catch (error) {
      check(name, false);
      log('Unexpected error: $error');
    }
  }

  Future<void> signIn(String email) async {
    await _auth.signOut();

    await _auth.signInWithEmailAndPassword(email: email, password: password);

    await _auth.currentUser!.getIdToken(true);

    await Future<void>.delayed(const Duration(seconds: 2));
  }

  Future<void> runTests() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final ownerEmail = 'photo.owner.$timestamp@example.com';

      final otherEmail = 'photo.other.$timestamp@example.com';

      final imageData = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwC'
        'AAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=',
      );

      final privateMetadata = SettableMetadata(
        contentType: 'image/png',
        customMetadata: {'isPublic': 'false'},
      );

      // Create the owner account.
      await _auth.signOut();

      final ownerCredential = await _auth.createUserWithEmailAndPassword(
        email: ownerEmail,
        password: password,
      );

      await ownerCredential.user!.getIdToken(true);

      final ownerId = ownerCredential.user!.uid;

      // Create a private photo.
      final photo = await _photoService.createPhoto(
        huntId: 'security-test-hunt',
        clueId: 'security-test-clue',
        imageData: imageData,
        overlayType: 'treasure',
        contentType: 'image/png',
      );

      final photoRef = _storage.ref(photo.storagePath);

      final photoDoc = _db.collection('photos').doc(photo.photoId);

      log('Owner account created');
      log('Private photo created');

      // Create another account.
      await _auth.signOut();

      final otherCredential = await _auth.createUserWithEmailAndPassword(
        email: otherEmail,
        password: password,
      );

      await otherCredential.user!.getIdToken(true);

      final otherId = otherCredential.user!.uid;

      if (ownerId == otherId) {
        throw StateError('Test accounts must be different.');
      }

      await Future<void>.delayed(const Duration(seconds: 2));

      log('Second account created');

      // T1: Upload to another user's folder.
      await expectDenied('T1 - Unauthorized upload blocked', () async {
        await _storage
            .ref('ar_photos/$ownerId/unauthorized')
            .putData(imageData, privateMetadata);
      });

      // T2: Read another user's private image.
      await expectDenied('T2 - Private image access blocked', () async {
        await photoRef.getData(5 * 1024 * 1024);
      });

      // T3: Read private Firestore metadata.
      await expectDenied('T3 - Private metadata access blocked', () async {
        await photoDoc.get(const GetOptions(source: Source.server));
      });

      // T4: Change another user's visibility.
      await expectDenied(
        'T4 - Unauthorized visibility change blocked',
        () async {
          await photoRef.updateMetadata(
            SettableMetadata(customMetadata: {'isPublic': 'true'}),
          );
        },
      );

      // T5: Delete another user's image.
      await expectDenied('T5 - Unauthorized deletion blocked', () async {
        await photoRef.delete();
      });

      // T6: Change the photo owner.
      await expectDenied('T6 - Ownership manipulation blocked', () async {
        await photoDoc.update({'userId': otherId});
      });

      // T7: Upload an unsupported content type.
      await expectDenied('T7 - Invalid file type blocked', () async {
        await _storage
            .ref('ar_photos/$otherId/invalid-type')
            .putData(
              Uint8List.fromList([1, 2, 3]),
              SettableMetadata(
                contentType: 'text/plain',
                customMetadata: {'isPublic': 'false'},
              ),
            );
      });

      // T8: Upload a file larger than 5 MB.
      await expectDenied('T8 - Oversized file blocked', () async {
        await _storage
            .ref('ar_photos/$otherId/large-file')
            .putData(Uint8List(5 * 1024 * 1024 + 1), privateMetadata);
      });

      // T9: Create a public image directly.
      await expectDenied('T9 - Direct public upload blocked', () async {
        await _storage
            .ref('ar_photos/$otherId/public-upload')
            .putData(
              imageData,
              SettableMetadata(
                contentType: 'image/png',
                customMetadata: {'isPublic': 'true'},
              ),
            );
      });

      // Owner makes the photo public.
      await signIn(ownerEmail);

      await _photoService.updatePhotoVisibility(
        photoId: photo.photoId,
        isPublic: true,
      );

      // T10: Another user can read a public photo.
      await signIn(otherEmail);

      final publicData = await photoRef.getData(5 * 1024 * 1024);

      final publicDoc = await photoDoc.get(
        const GetOptions(source: Source.server),
      );

      check(
        'T10 - Public photo access allowed',
        publicData != null &&
            publicData.length == imageData.length &&
            publicDoc.data()?['isPublic'] == true,
      );

      // Owner makes the photo private again.
      await signIn(ownerEmail);

      await _photoService.updatePhotoVisibility(
        photoId: photo.photoId,
        isPublic: false,
      );

      await signIn(otherEmail);

      // T11: Access must be denied again.
      await expectDenied('T11 - Private access restored', () async {
        await photoRef.getData(5 * 1024 * 1024);
      });

      // Make the photo public for the signed-out test.
      await signIn(ownerEmail);

      await _photoService.updatePhotoVisibility(
        photoId: photo.photoId,
        isPublic: true,
      );

      await _auth.signOut();

      await Future<void>.delayed(const Duration(seconds: 2));

      // T12: Signed-out users cannot access public photos.
      await expectDenied('T12 - Signed-out access blocked', () async {
        await photoRef.getData(5 * 1024 * 1024);
      });

      // Clean up the test photo.
      await signIn(ownerEmail);

      await _photoService.deletePhoto(photo.photoId);

      log('Test photo cleaned up');
    } catch (error, stackTrace) {
      log('ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      log('RESULT: $_passed / 12 tests passed');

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
        title: const Text('Storage Security Test'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              '$_passed / 12 Tests Passed',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: _passed == 12 ? Colors.green : Colors.blue,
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
