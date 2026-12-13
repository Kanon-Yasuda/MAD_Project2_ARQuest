import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

import '../test/models/clue_model.dart';
import '../test/services/hunt_service.dart';
import '../test/services/photo_service.dart';

class CameraScreen extends StatefulWidget {
  final String huntId;

  const CameraScreen({super.key, required this.huntId});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  List<ClueModel> clues = [];
  ClueModel? selectedClue;

  bool isLoading = true;
  bool isUploading = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadCameraAndClues();
  }

  Future<void> loadCameraAndClues() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera was found.');
      }

      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller!.initialize();

      final loadedClues = await HuntService().getClues(widget.huntId);

      if (!mounted) return;

      setState(() {
        clues = loadedClues;
        if (clues.isNotEmpty) {
          selectedClue = clues.first;
        }
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> takePhoto() async {
    if (controller == null ||
        !controller!.value.isInitialized ||
        selectedClue == null) {
      return;
    }

    setState(() => isUploading = true);

    try {
      final photo = await controller!.takePicture();
      final imageData = await photo.readAsBytes();

      await PhotoService().createPhoto(
        huntId: widget.huntId,
        clueId: selectedClue!.clueId,
        imageData: imageData,
        contentType: 'image/jpeg',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo saved successfully!')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save photo: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Mode'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(child: Text(errorMessage!))
              : clues.isEmpty
                  ? const Center(child: Text('No clues were found.'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Find the Treasure',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<ClueModel>(
                            value: selectedClue,
                            decoration: const InputDecoration(
                              labelText: 'Choose a clue',
                              border: OutlineInputBorder(),
                            ),
                            items: clues.map((clue) {
                              return DropdownMenuItem(
                                value: clue,
                                child: Text('Clue ${clue.order}'),
                              );
                            }).toList(),
                            onChanged: (clue) {
                              setState(() => selectedClue = clue);
                            },
                          ),
                          const SizedBox(height: 16),
                          if (selectedClue != null)
                            Text(
                              selectedClue!.hint,
                              style: const TextStyle(fontSize: 18),
                            ),
                          const SizedBox(height: 20),
                          if (controller != null &&
                              controller!.value.isInitialized)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AspectRatio(
                                aspectRatio: controller!.value.aspectRatio,
                                child: CameraPreview(controller!),
                              ),
                            ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: isUploading ? null : takePhoto,
                            icon: const Icon(Icons.camera_alt),
                            label: Text(
                              isUploading ? 'Saving Photo...' : 'Take Photo',
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }
}