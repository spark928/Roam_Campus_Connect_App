import 'package:vmap/vmap.dart';

class Waypoint {
  final String name;
  final LatLng position;

  const Waypoint({
    required this.name,
    required this.position,
  });
}
