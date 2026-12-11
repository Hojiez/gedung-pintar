/// A circular area around the building, used later for GPS attendance.
/// Placeholder only in Phase 1: nothing reads the device location yet.
class GeoFence {
  const GeoFence({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  final double latitude;
  final double longitude;
  final double radiusMeters;
}

/// One physical building. The top of the tenant hierarchy:
/// Building -> Companies -> Users.
class Building {
  const Building({
    required this.id,
    required this.name,
    required this.geofence,
    this.totalFloors = 10,
  });

  final String id;
  final String name;
  final GeoFence geofence;
  final int totalFloors;

  Building copyWith({
    String? name,
    GeoFence? geofence,
    int? totalFloors,
  }) => Building(
    id: id,
    name: name ?? this.name,
    geofence: geofence ?? this.geofence,
    totalFloors: totalFloors ?? this.totalFloors,
  );
}
