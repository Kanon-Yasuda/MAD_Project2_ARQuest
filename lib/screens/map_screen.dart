import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

import '../test/services/hunt_service.dart';
import '../test/services/progress_service.dart';
import '../test/models/clue_model.dart';

class MapScreen extends StatefulWidget {
  final String huntId;

  const MapScreen({super.key, required this.huntId});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final HuntService huntService = HuntService();
  final ProgressService progressService = ProgressService();

  List<ClueModel> clues = [];
  ClueModel? selectedClue;
  final Set<String> completedClues = {};

  Position? currentPosition;
  bool isLoading = true;
  bool isChecking = false;
  String? errorMessage;
  String? locationMessage;

  @override
  void initState() {
    super.initState();
    loadMap();
  }

  Future<void> loadMap() async {
    try {
      final loadedClues = await huntService.getClues(widget.huntId);

      if (loadedClues.isEmpty) {
        throw Exception('No clues were found for this hunt.');
      }

      await progressService.startHunt(widget.huntId);

      final savedProgress =
        await progressService.getProgress(widget.huntId);

      if (!mounted) return;

      setState(() {
        clues = loadedClues;
        selectedClue = clues.first;

        completedClues.clear();
        completedClues.addAll(
          savedProgress?.completedClues ?? [],
        );
      });

      try {
        await progressService.startHunt(widget.huntId);
      } catch (e) {
        if (mounted) {
          setState(() {
            locationMessage = 'Could not register hunt start: $e';
          });
        }
      }

      await getLocation();

      if (!mounted) return;

      setState(() {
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

  Future<void> getLocation() async {
    try {
      bool serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        setState(() {
          locationMessage = 'Please enable location services.';
        });
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          locationMessage = 'Location permission is required for Map Mode.';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        currentPosition = position;
        locationMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        locationMessage = 'Could not get your location: $e';
      });
    }
  }

  double? get distanceToClue {
    if (currentPosition == null || selectedClue == null) {
      return null;
    }

    return huntService.calculateDistance(
      currentPosition!.latitude,
      currentPosition!.longitude,
      selectedClue!.latitude,
      selectedClue!.longitude,
    );
  }

  Future<void> completeSelectedClue() async {
    if (selectedClue == null || currentPosition == null) {
      return;
    }

    setState(() => isChecking = true);

    try {
      final result = await progressService.completeClue(
        huntId: widget.huntId,
        clueId: selectedClue!.clueId,
        latitude: currentPosition!.latitude,
        longitude: currentPosition!.longitude,
      );

      if (!mounted) return;

      final alreadyCompleted =
          result['alreadyCompleted'] == true;

      final success = result['success'] == true;

      if (success) {
        setState(() {
          completedClues.add(selectedClue!.clueId);
        });

        final points = result['pointsEarned'] ?? 0;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              alreadyCompleted
                  ? 'You already completed this clue.'
                  : 'Clue completed! You earned $points points.',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ??
                  'You are not close enough to this location.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not complete clue: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isChecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstClue = clues.isNotEmpty ? clues.first : null;

    final mapCenter = currentPosition != null
        ? LatLng(
            currentPosition!.latitude,
            currentPosition!.longitude,
          )
        : firstClue != null
            ? LatLng(firstClue.latitude, firstClue.longitude)
            : const LatLng(33.7530, -84.3850);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Mode'),
        actions: [
          IconButton(
            onPressed: getLocation,
            icon: const Icon(Icons.my_location),
            tooltip: 'Refresh location',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(errorMessage!),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: mapCenter,
                          initialZoom: 16,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.arquest_madproject',
                          ),
                          MarkerLayer(
                            markers: [
                              if (currentPosition != null)
                                Marker(
                                  point: LatLng(
                                    currentPosition!.latitude,
                                    currentPosition!.longitude,
                                  ),
                                  width: 45,
                                  height: 45,
                                  child: const Icon(
                                    Icons.person_pin_circle,
                                    color: Colors.blue,
                                    size: 40,
                                  ),
                                ),
                              ...clues.map((clue) {
                                final isCompleted =
                                    completedClues.contains(clue.clueId);

                                return Marker(
                                  point: LatLng(
                                    clue.latitude,
                                    clue.longitude,
                                  ),
                                  width: 45,
                                  height: 45,
                                  child: Icon(
                                    isCompleted
                                        ? Icons.check_circle
                                        : Icons.location_on,
                                    color: isCompleted
                                        ? Colors.green
                                        : Colors.red,
                                    size: 38,
                                  ),
                                );
                              }),
                            ],
                          ),
                          const RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution('OpenStreetMap contributors'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (locationMessage != null)
                            Text(
                              locationMessage!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          const Text(
                            'Current Clue',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<ClueModel>(
                            value: selectedClue,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'Select a clue',
                            ),
                            items: clues.map((clue) {
                              return DropdownMenuItem(
                                value: clue,
                                child: Text('Clue ${clue.order}'),
                              );
                            }).toList(),
                            onChanged: (clue) {
                              setState(() {
                                selectedClue = clue;
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          if (selectedClue != null)
                            Text(selectedClue!.hint),
                          const SizedBox(height: 10),
                          Text(
                            distanceToClue == null
                                ? 'Your location is unavailable.'
                                : 'Distance: ${distanceToClue!.round()} meters',
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: currentPosition == null ||
                                    isChecking ||
                                    selectedClue == null
                                ? null
                                : completeSelectedClue,
                            child: Text(
                              isChecking
                                  ? 'Checking Location...'
                                  : 'Check Location',
                            ),
                          ),
                          Text(
                            '${completedClues.length} of ${clues.length} clues completed',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}