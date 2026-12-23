import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/activities/models/activity.dart';
import 'package:roam_campus_connect/features/activities/services/activity_service.dart';
import 'package:roam_campus_connect/features/campus_map/data/department_locations.dart';
import 'package:roam_campus_connect/features/campus_map/widgets/activity_pilll_menu.dart';
import 'package:vmap/vmap.dart';
import 'package:roam_campus_connect/features/campus_map/models/waypoint.dart';
import 'package:roam_campus_connect/features/campus_map/services/route_service.dart';
import 'package:lottie/lottie.dart';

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

  static const double north = 11.343;
  static const double south = 11.300;
  static const double east = 75.956;
  static const double west = 75.915;

  List<LatLng> routePoints = [];
  bool isLoadingRoute = false;
  bool isJourneyPanelOpen = false;

  List<Activity> activities = [];
  bool isLoadingActivities = true;

  late final ValueNotifier<double> mapZoom;

  final GlobalKey _activityFabKey = GlobalKey();

  static final VmapPalette roamPalette = VmapPalette.light.copyWith(
    background: const Color(0xFFF3F0E5),
    residential: const Color(0xFFF4E8D8),
    commercial: const Color(0xFFF5DDC9),
    school: const Color(0xFFE7EEDC),
    grass: const Color(0xFFCBE6B5),
    park: const Color(0xFFA9D99C),
    wood: const Color(0xFF8BC58A),
    pitch: const Color(0xFF91D49A),
    water: const Color.fromARGB(255, 82, 170, 192),
    building: const Color(0xFFF0C9A5),
    road: const Color(0xFFFFF8E9),
    roadMajor: const Color(0xFFF9E8CB),
    pedestrian: const Color(0xFFEED8B9),
    path: const Color(0xFFE7C99F),
    labelPrimary: const Color(0xFF39483B),
    labelSecondary: const Color(0xFF687765),
    labelRoad: const Color(0xFF827765),
    halo: const Color(0xFFF9F6EC),
  );

  final List<Waypoint> waypoints = [];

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

    _loadActivities();
  }

  Future<void> _loadActivities() async {
    try {
      final fetchedActivities = await ActivityService().fetchActivities();

      if (!mounted) return;

      setState(() {
        activities = fetchedActivities;
        isLoadingActivities = false;
      });
    } catch (e) {
      debugPrint('ACTIVITY LOAD ERROR: $e');

      if (!mounted) return;

      setState(() {
        isLoadingActivities = false;
      });
    }
  }

  @override
  void dispose() {
    mapZoom.dispose();
    super.dispose();
  }

  Future<void> showActivityTypeMenu() async {
    final renderBox =
        _activityFabKey.currentContext!.findRenderObject() as RenderBox;

    final buttonPosition = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;

    final screenWidth = MediaQuery.of(context).size.width;

    final selectedType = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Stack(
          children: [
            Positioned(
              top: buttonPosition.dy + buttonSize.height + 12,
              right: screenWidth - buttonPosition.dx - buttonSize.width,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 120,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F9F5),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 18,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _activityTypeOption(
                        context,
                        'Event',
                        Icons.event,
                        'event',
                      ),
                      const SizedBox(height: 5),
                      _activityTypeOption(
                        context,
                        'Hangout',
                        Icons.groups,
                        'hangout',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position:
              Tween<Offset>(
                begin: const Offset(0, -0.15),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ),
              ),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
    );

    if (selectedType != null && mounted) {
      showCreateActivityForm(selectedType);
    }
  }

  Widget _activityTypeOption(
    BuildContext context,
    String label,
    IconData icon,
    String type,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.pop(context, type),
      child: Container(
        width: 125,
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF287A52), size: 25),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF29372D),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> showCreateActivityForm(String type) async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    String selectedLocation = departmentLocations.first.name;
    bool isSaving = false;

    await showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Create activity',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.88,
                  constraints: const BoxConstraints(maxHeight: 550),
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
                              onPressed: () => Navigator.pop(dialogContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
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
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: selectedLocation,
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          items: departmentLocations.map((place) {
                            return DropdownMenuItem(
                              value: place.name,
                              child: Text(place.name),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              updateDialog(() {
                                selectedLocation = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (titleController.text.trim().isEmpty) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Enter a title first.'),
                                        ),
                                      );
                                      return;
                                    }

                                    updateDialog(() => isSaving = true);

                                    try {
                                      final place = departmentLocations
                                          .firstWhere(
                                            (p) => p.name == selectedLocation,
                                          );

                                      await ActivityService().createActivity(
                                        type: type,
                                        title: titleController.text.trim(),
                                        description: descriptionController.text
                                            .trim(),
                                        locationName: place.name,
                                        latitude: place.position.latitude,
                                        longitude: place.position.longitude,
                                      );

                                      if (!mounted) return;

                                      Navigator.pop(dialogContext);
                                      await _loadActivities();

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
                                      updateDialog(() => isSaving = false);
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
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF287A52),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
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
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1).animate(animation),
            child: child,
          ),
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  void addWaypoint(String name, LatLng position) {
    setState(() {
      isJourneyPanelOpen = true;
      waypoints.add(
        Waypoint(name: name, position: position),
      );
    });

    widget.onJourneyChanged?.call(true);

    debugPrint('WAYPOINT ADDED: $name');
    debugPrint('TOTAL WAYPOINTS: ${waypoints.length}');
  }

  void removeWaypoint(int index) {
    setState(() {
      waypoints.removeAt(index);
      routePoints.clear();
    });
  }

  void closeJourneyPanel() {
    setState(() {
      isJourneyPanelOpen = false;
    });

    widget.onJourneyChanged?.call(false);
  }

  void openJourneyPanel() {
    setState(() {
      isJourneyPanelOpen = true;
    });

    widget.onJourneyChanged?.call(true);
  }

  Future<void> buildRoute() async {
    if (waypoints.length < 2) return;

    setState(() {
      isLoadingRoute = true;
    });

    try {
      final route = await RouteService.getWalkingRoute(
        waypoints.map((waypoint) => waypoint.position).toList(),
      );

      setState(() {
        routePoints = route;
      });

      debugPrint('ROUTE POINTS: ${routePoints.length}');
    } catch (e) {
      debugPrint('ROUTE ERROR: $e');
    } finally {
      setState(() {
        isLoadingRoute = false;
      });
    }
  }

  void restrictCamera(VmapCamera camera) {
    final lat = camera.center.latitude.clamp(south, north);
    final lng = camera.center.longitude.clamp(west, east);

    if (lat != camera.center.latitude || lng != camera.center.longitude) {
      controller.camera = camera.copyWith(
        center: LatLng(lat, lng),
      );
    }
  }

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
                    color: Color(0xFFD4D5CE),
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
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    addWaypoint(name, position);
                    Navigator.pop(sheetContext);
                  },
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Add waypoint'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void showActivityDetails({
    required String title,
    required String category,
    required String description,
    required String location,
    required LatLng position,
    required Color color,
    required IconData icon,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          decoration: const BoxDecoration(
            color: Color(0xFFF9F9F5),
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
              const SizedBox(height: 22),
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: color,
                    child: Icon(icon, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF858780),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF29372D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF555B52),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 19,
                    color: Color(0xFF718071),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    location,
                    style: const TextStyle(
                      color: Color(0xFF718071),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${position.latitude.toStringAsFixed(5)}, '
                '${position.longitude.toStringAsFixed(5)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF858780),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget buildJourneyPanel() {
    return DraggableScrollableSheet(
      initialChildSize: 0.22,
      minChildSize: 0.16,
      maxChildSize: 0.60,
      snap: true,
      snapSizes: const [0.22, 0.60],
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF9F9F5),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(26),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 15,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5D8CF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Your journey',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF29372D),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${waypoints.length} ${waypoints.length == 1 ? 'stop' : 'stops'}',
                        style: const TextStyle(
                          color: Color(0xFF718071),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      IconButton(
                        onPressed: closeJourneyPanel,
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: waypoints.length < 2 || isLoadingRoute
                      ? null
                      : buildRoute,
                  icon: const Icon(Icons.directions_walk),
                  label: Text(
                    isLoadingRoute ? 'Finding route...' : 'Show walking route',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF287A52),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (waypoints.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Tap a place on the map to add your first stop.',
                    style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                  ),
                ),
              ...waypoints.asMap().entries.map((entry) {
                final index = entry.key;
                final waypoint = entry.value;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFF477B60),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Color.fromARGB(255, 67, 67, 67),
                      ),
                    ),
                  ),
                  title: Text(
                    waypoint.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color.fromARGB(255, 78, 77, 77),
                      fontSize: 14,
                    ),
                  ),
                  trailing: IconButton(
                    onPressed: () => removeWaypoint(index),
                    icon: const Icon(
                      Icons.close,
                      color: Color(0xFF858780),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Vmap(
            onCameraMove: (camera) {
              mapZoom.value = camera.zoom;
            },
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
                '#F3F1E8',
              ),
              VmapStyleEdit.paint(
                'park',
                'fill-color',
                '#A8D69A',
              ),
              VmapStyleEdit.paint(
                'landcover_grass',
                'fill-color',
                '#8FCB79',
              ),
              VmapStyleEdit.paint(
                'landcover_wood',
                'fill-color',
                '#5F9F68',
              ),
              VmapStyleEdit.paint(
                'landuse_pitch',
                'fill-color',
                '#83C98B',
              ),
              VmapStyleEdit.paint(
                'landuse_track',
                'fill-color',
                '#E8A66B',
              ),
              VmapStyleEdit.paint(
                'water',
                'fill-color',
                '#83C5DA',
              ),
              VmapStyleEdit.paint(
                'building',
                'fill-color',
                '#E8CBA5',
              ),
              VmapStyleEdit.paint(
                'building-3d',
                'fill-extrusion-color',
                '#E8CBA5',
              ),
            ],
            pins: VmapPins.standard,
            overlay: VmapOverlay(
              sources: {
                'walking-route': {
                  'type': 'geojson',
                  'data': {
                    'type': 'Feature',
                    'geometry': {
                      'type': 'LineString',
                      'coordinates': routePoints.map((point) {
                        return [
                          point.longitude,
                          point.latitude,
                        ];
                      }).toList(),
                    },
                    'properties': {},
                  },
                },
              },
              layers: [
                {
                  'id': 'walking-route-line',
                  'type': 'line',
                  'source': 'walking-route',
                  'paint': {
                    'line-color': '#287A52',
                    'line-width': 5,
                  },
                  'layout': {
                    'line-cap': 'round',
                    'line-join': 'round',
                  },
                },
              ],
            ),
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

              // Waypoint markers
              ...waypoints.asMap().entries.map((entry) {
                final index = entry.key;
                final waypoint = entry.value;

                return VmapMarker(
                  point: waypoint.position,
                  width: 40,
                  height: 45,
                  name: waypoint.name,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF477B60),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),

              // Dynamic activity markers from Supabase
              ...activities
                  .where(
                    (activity) =>
                        activity.latitude != null && activity.longitude != null,
                  )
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

                    // Keep animation files in Flutter; Supabase stores activity data.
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
                          showActivityDetails(
                            title: activity.title,
                            category: isEvent ? 'Event' : 'Hangout',
                            description: activity.description ?? '',
                            location: activity.locationName,
                            position: position,
                            color: color,
                            icon: icon,
                          );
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

          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 0,
            child: isJourneyPanelOpen
                ? buildJourneyPanel()
                : const SizedBox.shrink(),
          ),

          if (waypoints.isNotEmpty && !isJourneyPanelOpen)
            Positioned(
              right: 16,
              bottom: 100,
              child: ElevatedButton.icon(
                onPressed: openJourneyPanel,
                icon: const Icon(Icons.route),
                label: const Text('Journey'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF287A52),
                  foregroundColor: Colors.white,
                  elevation: 5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 20,
            top: 100,
            child: ActivityPillMenu(
              onSelected: (type) {
                showCreateActivityForm(type);
              },
            ),
          ),
        ],
      ),
    );
  }
}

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
