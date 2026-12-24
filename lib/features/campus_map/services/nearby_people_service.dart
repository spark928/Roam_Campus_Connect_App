import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NearbyPeopleService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static StreamSubscription<Position>? _locationSubscription;

  // --------------------------------------------------
  // CHECK LOCATION PERMISSION
  // --------------------------------------------------

  static Future<bool> _checkLocationPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        debugPrint('GPS SERVICES ARE DISABLED');
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('GPS PERMISSION NOT GRANTED');
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('LOCATION PERMISSION ERROR: $e');
      return false;
    }
  }

  // --------------------------------------------------
  // GET CURRENT GPS POSITION
  // --------------------------------------------------

  static Future<Position?> _getPosition() async {
    try {
      final permitted = await _checkLocationPermission();

      if (!permitted) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      debugPrint('GET GPS POSITION ERROR: $e');
      return null;
    }
  }

  // --------------------------------------------------
  // UPLOAD LOCATION TO SUPABASE
  // --------------------------------------------------

  static Future<bool> uploadPosition(Position position) async {
    try {
      final user = _supabase.auth.currentUser;

      if (user == null) {
        debugPrint('LOCATION UPLOAD FAILED: NO AUTH USER');
        return false;
      }

      debugPrint('UPLOADING LOCATION FOR USER: ${user.id}');

      await _supabase.from('user_locations').upsert({
        'user_id': user.id,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'is_sharing': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      debugPrint(
        'LOCATION UPLOAD SUCCESS: '
        '${position.latitude}, ${position.longitude}',
      );

      return true;
    } catch (e) {
      debugPrint('LOCATION UPLOAD FAILED: $e');
      return false;
    }
  }

  // --------------------------------------------------
  // ONE-TIME LOCATION UPDATE
  // --------------------------------------------------

  static Future<bool> updateMyLocation() async {
    final position = await _getPosition();

    if (position == null) return false;

    return uploadPosition(position);
  }

  // --------------------------------------------------
  // START CONTINUOUS LOCATION TRACKING
  // --------------------------------------------------

  static Future<bool> startForegroundTracking() async {
    try {
      // Cancel only the previous subscription.
      // Do not disable sharing here.
      await _locationSubscription?.cancel();
      _locationSubscription = null;

      final user = _supabase.auth.currentUser;

      if (user == null) {
        debugPrint('TRACKING FAILED: USER NOT LOGGED IN');
        return false;
      }

      debugPrint('STARTING LOCATION TRACKING FOR: ${user.id}');

      // Upload the first location before reporting success.
      final initialPosition = await _getPosition();

      if (initialPosition == null) {
        debugPrint('TRACKING FAILED: COULD NOT GET INITIAL GPS');
        return false;
      }

      final uploaded = await uploadPosition(initialPosition);

      if (!uploaded) {
        debugPrint('TRACKING FAILED: INITIAL UPLOAD FAILED');
        return false;
      }

      // Start continuous GPS updates.
      final stream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      );

      _locationSubscription = stream.listen(
        (position) async {
          debugPrint('NEW GPS POSITION RECEIVED');

          final success = await uploadPosition(position);

          if (!success) {
            debugPrint('CONTINUOUS LOCATION UPLOAD FAILED');
          }
        },
        onError: (error) {
          debugPrint('GPS STREAM ERROR: $error');
        },
      );

      debugPrint('LOCATION TRACKING STARTED SUCCESSFULLY');

      return true;
    } catch (e) {
      debugPrint('START TRACKING ERROR: $e');
      return false;
    }
  }

  // --------------------------------------------------
  // STOP TRACKING
  // --------------------------------------------------

  static Future<void> stopForegroundTracking() async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;

    final user = _supabase.auth.currentUser;

    if (user == null) return;

    try {
      await _supabase
          .from('user_locations')
          .update({
            'is_sharing': false,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', user.id);

      debugPrint('LOCATION SHARING DISABLED FOR ${user.id}');
    } catch (e) {
      debugPrint('COULD NOT DISABLE LOCATION SHARING: $e');
    }
  }

  // --------------------------------------------------
  // GET PEOPLE WITHIN 1 KM
  // --------------------------------------------------

  static Future<List<Map<String, dynamic>>> getNearbyPeople() async {
    try {
      final position = await _getPosition();

      if (position == null) {
        debugPrint('NEARBY FETCH FAILED: GPS UNAVAILABLE');
        return [];
      }

      final result = await _supabase.rpc(
        'get_nearby_people',
        params: {
          'my_lat': position.latitude,
          'my_lon': position.longitude,
        },
      );

      final people = List<Map<String, dynamic>>.from(result);

      debugPrint('NEARBY PEOPLE FOUND: ${people.length}');

      return people;
    } catch (e) {
      debugPrint('NEARBY PEOPLE FETCH FAILED: $e');
      return [];
    }
  }
}
