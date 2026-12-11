import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';

abstract interface class BuildingRepository {
  /// The building the [requester] belongs to.
  Future<Result<Building>> getMyBuilding(AppUser requester);

  /// Building admin: update the current building's geofence.
  Future<Result<Building>> updateGeofence(
    AppUser requester, {
    required double latitude,
    required double longitude,
    required double radiusMeters,
  });

  /// Building admin: add a new tower/building.
  Future<Result<Building>> createBuilding(
    AppUser requester, {
    required String name,
    required int totalFloors,
    required double latitude,
    required double longitude,
    double radiusMeters = 100,
  });
}
