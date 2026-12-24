import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:roam_campus_connect/features/widgets/notification_bell.dart';
import 'package:vmap/vmap.dart';

import 'package:roam_campus_connect/features/activities/models/activity.dart';
import 'package:roam_campus_connect/features/activities/services/activity_service.dart';
import 'package:roam_campus_connect/features/activities/widgets/activity_details_screen.dart';
import 'package:roam_campus_connect/features/campus_map/data/department_locations.dart';
import 'package:roam_campus_connect/features/campus_map/services/nearby_people_service.dart';
import 'package:roam_campus_connect/features/campus_map/widgets/activity_pilll_menu.dart';

class Map3DTestScreen extends StatefulWidget {
  const Map3DTestScreen({
    super.key,
    this.onJourneyChanged,
  });

  final ValueChanged<bool>? onJourneyChanged;

  @override
  State<Map3DTestScreen> createState() => _Map3DTestScreenState();
}

class _Map3DTestScreenState extends State<Map3DTestScreen> {
  late final VmapController controller;
  late final ValueNotifier<double> mapZoom;

  late final TextEditingController titleController;
  late final TextEditingController descriptionController;
  late final TextEditingController participantsController;

  List<Activity> activities = [];

  LatLng? currentLocation;
  bool isLocating = false;

  @override
  void initState() {
    super.initState();

    controller = VmapController(
      const VmapCamera(
        center: LatLng(11.3219, 75.9353),
        zoom: 16,
        pitch: 55,
      ),
    );

    mapZoom = ValueNotifier<double>(16);

    titleController = TextEditingController();
    descriptionController = TextEditingController();
    participantsController = TextEditingController();

    _loadActivities();

    // Load the current GPS location and start sharing it.
    _initializeLocation();
  }

  // --------------------------------------------------
  // INITIALIZE LOCATION AND NEARBY TRACKING
  // --------------------------------------------------

  Future<void> _initializeLocation() async {
    // First load the GPS position for the map's blue marker.
    await _loadCurrentLocation();

    if (!mounted) return;

    // Start continuous GPS uploads to Supabase.
    final started = await NearbyPeopleService.startForegroundTracking();

    if (!mounted) {
      if (started) {
        await NearbyPeopleService.stopForegroundTracking();
      }
      return;
    }

    if (started) {
      debugPrint('NEARBY LOCATION TRACKING STARTED');
    } else {
      debugPrint('NEARBY LOCATION TRACKING FAILED');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not start location sharing. Check GPS permissions.',
          ),
        ),
      );
    }
  }

  // --------------------------------------------------
  // LOAD ACTIVITIES
  // --------------------------------------------------

  Future<void> _loadActivities() async {
    try {
      final fetchedActivities = await ActivityService().fetchActivities();

      if (!mounted) return;

      setState(() {
        activities = fetchedActivities;
      });

      debugPrint('Loaded ${activities.length} activities');
    } catch (e) {
      debugPrint('ACTIVITY LOAD ERROR: $e');
    }
  }

  // --------------------------------------------------
  // CURRENT LOCATION
  // --------------------------------------------------

  Future<LatLng?> _loadCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        debugPrint('Location services are disabled.');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('Location permission not granted.');
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final location = LatLng(
        position.latitude,
        position.longitude,
      );

      if (!mounted) return null;

      setState(() {
        currentLocation = location;
      });

      debugPrint(
        'CURRENT LOCATION: '
        '${position.latitude}, ${position.longitude}',
      );

      return location;
    } catch (e) {
      debugPrint('LOCATION ERROR: $e');
      return null;
    }
  }

  // --------------------------------------------------
  // RECENTER MAP
  // --------------------------------------------------

  Future<void> _goToCurrentLocation() async {
    if (isLocating) return;

    setState(() {
      isLocating = true;
    });

    try {
      final location = await _loadCurrentLocation();

      if (!mounted) return;

      if (location == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not get your location. Check GPS and permissions.',
            ),
          ),
        );
        return;
      }

      await controller.easeTo(
        controller.camera.copyWith(
          center: location,
          zoom: 17,
        ),
        duration: const Duration(milliseconds: 900),
      );
    } catch (e) {
      debugPrint('MAP RECENTER ERROR: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLocating = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  void dispose() {
    // Stop the GPS subscription and disable sharing.
    unawaited(
      NearbyPeopleService.stopForegroundTracking(),
    );

    mapZoom.dispose();
    titleController.dispose();
    descriptionController.dispose();
    participantsController.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // LOCATION PICKER
  // --------------------------------------------------

  Future<LatLng?> showLocationPicker({
    required LatLng initialPosition,
  }) async {
    final pickerController = VmapController(
      VmapCamera(
        center: initialPosition,
        zoom: 17,
        pitch: 0,
      ),
    );

    LatLng? pickedPosition;

    return showDialog<LatLng>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updatePicker) {
            return Dialog.fullscreen(
              child: Stack(
                children: [
                  Vmap(
                    controller: pickerController,
                    style: VmapStyle.url(
                      'https://tiles.openfreemap.org/styles/liberty',
                    ),
                    onTap: (point) {
                      updatePicker(() {
                        pickedPosition = point;
                      });
                    },
                    markers: [
                      if (pickedPosition != null)
                        VmapMarker(
                          point: pickedPosition!,
                          width: 50,
                          height: 60,
                          alignment: Alignment.bottomCenter,
                          child: const Icon(
                            Icons.location_pin,
                            color: Color(0xFFD97735),
                            size: 48,
                          ),
                        ),
                    ],
                  ),

                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          IconButton.filled(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            icon: const Icon(Icons.close),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Choose a location',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 25,
                    child: SafeArea(
                      child: ElevatedButton(
                        onPressed: pickedPosition == null
                            ? null
                            : () {
                                Navigator.pop(
                                  dialogContext,
                                  pickedPosition,
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF287A52),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                        ),
                        child: const Text('Confirm location'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --------------------------------------------------
  // CREATE EVENT / HANGOUT FORM
  // --------------------------------------------------

  Future<void> showCreateActivityForm(String type) async {
    titleController.clear();
    descriptionController.clear();
    participantsController.clear();

    final imagePicker = ImagePicker();

    String selectedLocation = 'Pinned location';

    LatLng selectedPosition = const LatLng(
      11.3219,
      75.9353,
    );

    bool isSaving = false;
    bool isPickingImages = false;

    DateTime selectedDate = DateUtils.dateOnly(
      DateTime.now().add(const Duration(hours: 1)),
    );

    final initialStart = TimeOfDay.fromDateTime(
      DateTime.now().add(const Duration(hours: 1)),
    );

    final initialEnd = TimeOfDay.fromDateTime(
      DateTime.now().add(const Duration(hours: 3)),
    );

    TimeOfDay startTime = initialStart;
    TimeOfDay endTime = initialEnd;

    List<XFile> selectedImages = [];

    String formatDate(DateTime date) {
      return '${date.day}/${date.month}/${date.year}';
    }

    DateTime combineDateAndTime(
      DateTime date,
      TimeOfDay time,
    ) {
      return DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    }

    await showGeneralDialog(
      context: this.context,
      barrierDismissible: false,
      barrierLabel: 'Create activity',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder:
          (
            dialogContext,
            animation,
            secondaryAnimation,
          ) {
            return StatefulBuilder(
              builder: (context, updateDialog) {
                return Center(
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.88,
                      constraints: const BoxConstraints(
                        maxHeight: 680,
                      ),
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9F9F5),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 25,
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header
                            Row(
                              children: [
                                Icon(
                                  type == 'event' ? Icons.event : Icons.groups,
                                  color: const Color(0xFF287A52),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    type == 'event'
                                        ? 'Create an event'
                                        : 'Start a hangout',
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF29372D),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: isSaving
                                      ? null
                                      : () {
                                          Navigator.pop(dialogContext);
                                        },
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // Title
                            TextField(
                              controller: titleController,
                              decoration: InputDecoration(
                                hintText: type == 'event'
                                    ? 'Event name'
                                    : 'What are you doing?',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Description
                            TextField(
                              controller: descriptionController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                hintText: 'Add a description...',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            const Text(
                              'Where?',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Location picker button
                            InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () async {
                                final position = await showLocationPicker(
                                  initialPosition: selectedPosition,
                                );

                                if (position != null && dialogContext.mounted) {
                                  updateDialog(() {
                                    selectedPosition = position;
                                    selectedLocation = 'Pinned location';
                                  });
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey.shade400,
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      color: Color(0xFF287A52),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Choose a point on the map',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${selectedPosition.latitude.toStringAsFixed(5)}, '
                                            '${selectedPosition.longitude.toStringAsFixed(5)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.map_outlined),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Date
                            const Text(
                              'Date',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),

                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.calendar_month),
                                label: Text(formatDate(selectedDate)),
                                onPressed: () async {
                                  final date = await showDatePicker(
                                    context: dialogContext,
                                    initialDate: selectedDate,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 365),
                                    ),
                                  );

                                  if (date != null && dialogContext.mounted) {
                                    updateDialog(() {
                                      selectedDate = date;
                                    });
                                  }
                                },
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Start and end time
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Starts at',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton(
                                          onPressed: () async {
                                            final time = await showTimePicker(
                                              context: dialogContext,
                                              initialTime: startTime,
                                            );

                                            if (time != null &&
                                                dialogContext.mounted) {
                                              updateDialog(() {
                                                startTime = time;
                                              });
                                            }
                                          },
                                          child: Text(
                                            startTime.format(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Ends at',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton(
                                          onPressed: () async {
                                            final time = await showTimePicker(
                                              context: dialogContext,
                                              initialTime: endTime,
                                            );

                                            if (time != null &&
                                                dialogContext.mounted) {
                                              updateDialog(() {
                                                endTime = time;
                                              });
                                            }
                                          },
                                          child: Text(
                                            endTime.format(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Participant limit
                            TextField(
                              controller: participantsController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                hintText: 'Maximum participants (optional)',
                                prefixIcon: const Icon(
                                  Icons.people_outline,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                            ),

                            // Event photos
                            if (type == 'event') ...[
                              const SizedBox(height: 20),
                              const Text(
                                'Event photos (up to 2)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 10),

                              Row(
                                children: [
                                  ...selectedImages.asMap().entries.map(
                                    (entry) {
                                      final index = entry.key;
                                      final image = entry.value;

                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 10,
                                        ),
                                        child: Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Image.file(
                                                File(image.path),
                                                width: 85,
                                                height: 85,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              top: 2,
                                              right: 2,
                                              child: GestureDetector(
                                                onTap: () {
                                                  updateDialog(() {
                                                    selectedImages.removeAt(
                                                      index,
                                                    );
                                                  });
                                                },
                                                child: const CircleAvatar(
                                                  radius: 12,
                                                  backgroundColor:
                                                      Colors.black54,
                                                  child: Icon(
                                                    Icons.close,
                                                    color: Colors.white,
                                                    size: 15,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),

                                  if (selectedImages.length < 2)
                                    GestureDetector(
                                      onTap: isPickingImages
                                          ? null
                                          : () async {
                                              updateDialog(() {
                                                isPickingImages = true;
                                              });

                                              try {
                                                final remaining =
                                                    2 - selectedImages.length;

                                                final images = await imagePicker
                                                    .pickMultiImage(
                                                      limit: remaining,
                                                      imageQuality: 85,
                                                    );

                                                if (images.isNotEmpty &&
                                                    dialogContext.mounted) {
                                                  updateDialog(() {
                                                    selectedImages.addAll(
                                                      images.take(remaining),
                                                    );
                                                  });
                                                }
                                              } catch (e) {
                                                debugPrint(
                                                  'IMAGE PICKER ERROR: $e',
                                                );

                                                if (mounted) {
                                                  ScaffoldMessenger.of(
                                                    this.context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Could not select images: $e',
                                                      ),
                                                    ),
                                                  );
                                                }
                                              } finally {
                                                if (dialogContext.mounted) {
                                                  updateDialog(() {
                                                    isPickingImages = false;
                                                  });
                                                }
                                              }
                                            },
                                      child: Container(
                                        width: 85,
                                        height: 85,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE5EDE5),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF287A52),
                                          ),
                                        ),
                                        child: const Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons
                                                  .add_photo_alternate_outlined,
                                              color: Color(0xFF287A52),
                                              size: 27,
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Add photo',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 22),

                            // Publish
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isSaving
                                    ? null
                                    : () async {
                                        if (titleController.text
                                            .trim()
                                            .isEmpty) {
                                          ScaffoldMessenger.of(
                                            this.context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Enter a title first.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        final startsAt = combineDateAndTime(
                                          selectedDate,
                                          startTime,
                                        );

                                        final endsAt = combineDateAndTime(
                                          selectedDate,
                                          endTime,
                                        );

                                        if (!startsAt.isAfter(
                                          DateTime.now(),
                                        )) {
                                          ScaffoldMessenger.of(
                                            this.context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Please choose a future start time.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        if (!endsAt.isAfter(startsAt)) {
                                          ScaffoldMessenger.of(
                                            this.context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'End time must be after start time.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        final participantText =
                                            participantsController.text.trim();

                                        final maxParticipants =
                                            participantText.isEmpty
                                            ? null
                                            : int.tryParse(
                                                participantText,
                                              );

                                        if (participantText.isNotEmpty &&
                                            (maxParticipants == null ||
                                                maxParticipants <= 0)) {
                                          ScaffoldMessenger.of(
                                            this.context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Enter a valid participant limit.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        updateDialog(() {
                                          isSaving = true;
                                        });

                                        try {
                                          await ActivityService()
                                              .createActivity(
                                                type: type,
                                                title: titleController.text
                                                    .trim(),
                                                description:
                                                    descriptionController.text
                                                        .trim(),
                                                locationName: selectedLocation,
                                                latitude:
                                                    selectedPosition.latitude,
                                                longitude:
                                                    selectedPosition.longitude,
                                                startsAt: startsAt,
                                                endsAt: endsAt,
                                                maxParticipants:
                                                    maxParticipants,
                                                imageFilePaths: selectedImages
                                                    .map((image) => image.path)
                                                    .toList(),
                                              );

                                          if (!mounted) return;

                                          Navigator.pop(dialogContext);

                                          await _loadActivities();

                                          if (!mounted) return;

                                          ScaffoldMessenger.of(
                                            this.context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Published successfully!',
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          debugPrint('PUBLISH ERROR: $e');

                                          if (dialogContext.mounted) {
                                            updateDialog(() {
                                              isSaving = false;
                                            });
                                          }

                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              this.context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Could not publish: $e',
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF287A52),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  isSaving ? 'Publishing...' : 'Publish',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
      transitionBuilder:
          (
            context,
            animation,
            secondaryAnimation,
            child,
          ) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: 0.92,
                  end: 1,
                ).animate(animation),
                child: child,
              ),
            );
          },
    );
  }

  // --------------------------------------------------
  // PLACE DETAILS
  // --------------------------------------------------

  void showPlaceDetails({
    required String name,
    required String category,
    required LatLng position,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          decoration: const BoxDecoration(
            color: Color(0xFFF7F7F4),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4D5CE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                category.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: Color(0xFF858780),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF20221F),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${position.latitude.toStringAsFixed(5)}, '
                '${position.longitude.toStringAsFixed(5)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF858780),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // ACTIVITY DETAILS
  // --------------------------------------------------

  void showActivityDetails(Activity activity) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (sheetContext) {
        return ActivityDetailsSheet(activity: activity);
      },
    );
  }

  // --------------------------------------------------
  // MAIN MAP UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Vmap(
            onCameraMove: (camera) {
              mapZoom.value = camera.zoom;
            },
            minZoom: 13,
            maxZoom: 19,
            onFeatureTap: (feature, point) {
              if (feature.sourceLayer == 'building') {
                debugPrint('BUILDING: ${feature.properties}');
                debugPrint('BUILDING ID: ${feature.id}');
                debugPrint('BUILDING LOCATION: $point');
              }

              final name = feature.properties['name'];
              final category = feature.properties['class'];

              if (name == null || name.toString().trim().isEmpty) {
                return;
              }

              showPlaceDetails(
                name: name.toString(),
                category: category?.toString() ?? 'Place',
                position: point,
              );
            },
            controller: controller,
            style: VmapStyle.url(
              'https://tiles.openfreemap.org/styles/liberty',
            ),
            styleEdits: [
              VmapStyleEdit.paint(
                'background',
                'background-color',
                '#20272D',
              ),
              VmapStyleEdit.paint(
                'park',
                'fill-color',
                '#293F35',
              ),
              VmapStyleEdit.paint(
                'landcover_grass',
                'fill-color',
                '#304638',
              ),
              VmapStyleEdit.paint(
                'landcover_wood',
                'fill-color',
                '#243B30',
              ),
              VmapStyleEdit.paint(
                'landuse_pitch',
                'fill-color',
                '#354E3B',
              ),
              VmapStyleEdit.paint(
                'landuse_track',
                'fill-color',
                '#55483C',
              ),
              VmapStyleEdit.paint(
                'water',
                'fill-color',
                '#263F50',
              ),
              VmapStyleEdit.paint(
                'building',
                'fill-color',
                '#D2B887',
              ),
              VmapStyleEdit.paint(
                'building-3d',
                'fill-extrusion-color',
                '#B99B6B',
              ),
              VmapStyleEdit.paint(
                'road_minor',
                'line-color',
                '#89949D',
              ),
              VmapStyleEdit.paint(
                'road_secondary_tertiary',
                'line-color',
                '#A5ADB4',
              ),
              VmapStyleEdit.paint(
                'road_trunk_primary',
                'line-color',
                '#C2A875',
              ),
              VmapStyleEdit.paint(
                'road_motorway',
                'line-color',
                '#C2A875',
              ),
            ],
            pins: VmapPins.standard,
            markers: [
              // Department markers
              ...departmentLocations.map((place) {
                return VmapMarker(
                  point: place.position,
                  width: 24,
                  height: 24,
                  name: place.name,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      showPlaceDetails(
                        name: place.name,
                        category: 'Academic Department',
                        position: place.position,
                      );
                    },
                    child: Center(
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFF287A52),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),

              // Current GPS location marker
              if (currentLocation != null)
                VmapMarker(
                  point: currentLocation!,
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  name: 'Your location',
                  child: Container(
                    width: 25,
                    height: 25,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2585F5),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),

              // Event and Hangout markers
              ...activities
                  .where((activity) {
                    final now = DateTime.now();

                    if (activity.latitude == null ||
                        activity.longitude == null) {
                      return false;
                    }

                    final visibleFrom = activity.type == 'event'
                        ? activity.startsAt.subtract(
                            const Duration(minutes: 60),
                          )
                        : activity.startsAt;

                    return !now.isBefore(visibleFrom) &&
                        now.isBefore(activity.endsAt);
                  })
                  .map((activity) {
                    final position = LatLng(
                      activity.latitude!,
                      activity.longitude!,
                    );

                    final isEvent = activity.type == 'event';

                    final color = isEvent
                        ? const Color(0xFFD97735)
                        : const Color(0xFF287A52);

                    final icon = isEvent ? Icons.event : Icons.groups;

                    final animationAsset = isEvent
                        ? 'assets/animations/dancer-woman.json'
                        : 'assets/animations/man-waiving-hand.json';

                    return VmapMarker(
                      point: position,
                      width: 100,
                      height: 100,
                      alignment: Alignment.topCenter,
                      name: activity.title,
                      child: GestureDetector(
                        onTap: () {
                          showActivityDetails(activity);
                        },
                        child: ActivityMapMarker(
                          icon: icon,
                          color: color,
                          label: activity.title,
                          animationAsset: animationAsset,
                          zoomListenable: mapZoom,
                        ),
                      ),
                    );
                  }),
            ],
          ),

          // Notifications button
          Positioned(
            top: 30,
            right: 80,
            child: SafeArea(
              child: const NotificationBell(),
            ),
          ),

          // Add Event / Hangout menu
          Positioned(
            right: 20,
            top: 80,
            child: ActivityPillMenu(
              onSelected: (type) {
                showCreateActivityForm(type);
              },
            ),
          ),

          // Locate me button
          Positioned(
            right: 20,
            bottom: 110,
            child: SafeArea(
              child: FloatingActionButton.small(
                heroTag: 'roam_my_location',
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF2585F5),
                elevation: 5,
                onPressed: isLocating ? null : _goToCurrentLocation,
                child: isLocating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF2585F5),
                        ),
                      )
                    : const Icon(Icons.my_location),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// ANIMATED ACTIVITY MARKER
// --------------------------------------------------

class ActivityMapMarker extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String? animationAsset;
  final ValueListenable<double> zoomListenable;

  const ActivityMapMarker({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.animationAsset,
    required this.zoomListenable,
  });

  @override
  State<ActivityMapMarker> createState() => _ActivityMapMarkerState();
}

class _ActivityMapMarkerState extends State<ActivityMapMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _scale =
        Tween<double>(
          begin: 0.94,
          end: 1.04,
        ).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeInOut,
          ),
        );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: widget.zoomListenable,
      builder: (context, zoom, child) {
        final zoomScale = (0.30 + (zoom - 12) * 0.175).clamp(0.30, 1.0);

        return Transform.scale(
          scale: zoomScale,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: SizedBox(
        width: 100,
        height: 100,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedBuilder(
              animation: _scale,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scale.value,
                  child: child,
                );
              },
              child: widget.animationAsset != null
                  ? SizedBox(
                      width: 82,
                      height: 82,
                      child: Lottie.asset(
                        widget.animationAsset!,
                        fit: BoxFit.contain,
                        repeat: true,
                        animate: true,
                        onLoaded: (composition) {
                          debugPrint(
                            'LOTTIE LOADED: ${widget.animationAsset}',
                          );
                          debugPrint(
                            'Animation duration: ${composition.duration}',
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint(
                            'LOTTIE ERROR (${widget.animationAsset}): $error',
                          );

                          return Icon(
                            widget.icon,
                            color: widget.color,
                            size: 40,
                          );
                        },
                      ),
                    )
                  : Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: widget.color,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.icon,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
