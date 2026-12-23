import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:vmap/vmap.dart';

class RouteService {
  static Future<List<LatLng>> getWalkingRoute(
    List<LatLng> points,
  ) async {
    if (points.length < 2) {
      throw Exception('Add at least two waypoints.');
    }

    final url = Uri.parse(
      'https://valhalla1.openstreetmap.de/route',
    );

    final body = {
      'locations': points.map((point) {
        return {
          'lat': point.latitude,
          'lon': point.longitude,
          'type': 'break',
        };
      }).toList(),
      'costing': 'pedestrian',
      'units': 'kilometers',
      'format': 'osrm',
      'shape_format': 'geojson',
    };

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    debugPrint('ROUTE STATUS: ${response.statusCode}');
    debugPrint('ROUTE RESPONSE: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Route request failed: ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final routes = data['routes'] as List<dynamic>?;

    if (routes == null || routes.isEmpty) {
      throw Exception('No route found.');
    }

    final route = routes.first as Map<String, dynamic>;
    final legs = route['legs'] as List<dynamic>? ?? [];

    final routePoints = <LatLng>[];

    for (final leg in legs) {
      final steps = leg['steps'] as List<dynamic>? ?? [];

      for (final step in steps) {
        final geometry = step['geometry'] as Map<String, dynamic>?;
        final coordinates = geometry?['coordinates'] as List<dynamic>? ?? [];

        for (final coordinate in coordinates) {
          if (coordinate is List && coordinate.length >= 2) {
            final longitude = (coordinate[0] as num).toDouble();
            final latitude = (coordinate[1] as num).toDouble();

            routePoints.add(LatLng(latitude, longitude));
          }
        }
      }
    }

    if (routePoints.isEmpty) {
      throw Exception('Route returned no coordinates.');
    }

    return routePoints;
  }
}
