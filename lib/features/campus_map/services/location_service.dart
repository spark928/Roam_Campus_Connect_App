import 'package:geolocator/geolocator.dart';

class LocationService {
  static Future<bool> checkPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  static Future<Position?> getCurrentLocation() async {
    final hasPermission = await checkPermission();

    if (!hasPermission) return null;

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  /// Continuous location updates with an Android foreground service.
  static Future<Stream<Position>?> getForegroundLocationStream() async {
    final hasPermission = await checkPermission();

    if (!hasPermission) return null;

    return Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 0,
        intervalDuration: const Duration(minutes: 2),

        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'ROAM location active',
          notificationText:
              'ROAM updates your location to show nearby students.',
          notificationChannelName: 'ROAM Location Tracking',
          enableWakeLock: false,
          setOngoing: true,
        ),
      ),
    );
  }
}
