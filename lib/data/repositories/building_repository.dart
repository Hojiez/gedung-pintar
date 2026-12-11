import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';

abstract interface class BuildingRepository {
  /// The building the [requester] is working in right now.
  Future<Result<Building>> getMyBuilding(AppUser requester);

  /// Building admin: every building this admin manages.
  Future<Result<List<Building>>> listMyBuildings(AppUser requester);

  /// Building admin: make [buildingId] the active building. The caller must
  /// reload the user afterwards (the user's building id changes).
  Future<Result<void>> switchBuilding(AppUser requester, String buildingId);

  /// Building admin: change name, floors and location of a managed building.
  Future<Result<Building>> updateBuilding(
    AppUser requester, {
    required String id,
    required String name,
    required int totalFloors,
    required GeoFence geofence,
  });

  /// Building admin: add a new building. The admin manages it from then on.
  /// With [copyCatalogFrom], the services and rewards of that building are
  /// copied once; the two catalogs are independent afterwards.
  Future<Result<Building>> createBuilding(
    AppUser requester, {
    required String name,
    required int totalFloors,
    required double latitude,
    required double longitude,
    double radiusMeters = 100,
    String? copyCatalogFrom,
  });
}
