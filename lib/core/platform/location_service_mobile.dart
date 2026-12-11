import 'package:geolocator/geolocator.dart';

import 'location_service.dart';

class MobileLocationService implements LocationService {
  @override
  Future<GeoPosition?> getCurrentPosition() async {
    try {
      // Check if location services are enabled
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Location services are not enabled, return null
        return null;
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        // Request permission
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          // Permission denied
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Permission permanently denied
        return null;
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return GeoPosition(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      // Any error (timeout, etc), return null
      return null;
    }
  }
}

LocationService createLocationService() => MobileLocationService();
