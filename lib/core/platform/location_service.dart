/// Current GPS coordinates returned by [LocationService].
class GeoPosition {
  const GeoPosition({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Platform-agnostic GPS lookup (HTML5 Geolocation on web).
abstract interface class LocationService {
  Future<GeoPosition?> getCurrentPosition();
}
