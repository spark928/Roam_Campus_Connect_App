import 'package:vmap/vmap.dart';

class CampusPlace {
  final String id;
  final String name;
  final LatLng position;

  const CampusPlace({
    required this.id,
    required this.name,
    required this.position,
  });
}
