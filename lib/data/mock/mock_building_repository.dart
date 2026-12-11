import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';
import '../repositories/building_repository.dart';
import 'mock_database.dart';

class MockBuildingRepository implements BuildingRepository {
  MockBuildingRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<Building>> getMyBuilding(AppUser requester) async {
    await _db.simulateLatency();
    final building = _db.buildings
        .where((b) => b.id == requester.buildingId)
        .firstOrNull;
    return building == null
        ? const Result.err(NotFound())
        : Result.ok(building);
  }

  @override
  Future<Result<Building>> updateGeofence(
    AppUser requester, {
    required double latitude,
    required double longitude,
    required double radiusMeters,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    if (radiusMeters <= 0) {
      return const Result.err(
        ValidationFailure('Radius harus lebih dari 0 meter.'),
      );
    }
    final index = _db.buildings.indexWhere((b) => b.id == requester.buildingId);
    if (index == -1) return const Result.err(NotFound());
    final updated = _db.buildings[index].copyWith(
      geofence: GeoFence(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters,
      ),
    );
    _db.buildings[index] = updated;
    return Result.ok(updated);
  }

  @override
  Future<Result<Building>> createBuilding(
    AppUser requester, {
    required String name,
    required int totalFloors,
    required double latitude,
    required double longitude,
    double radiusMeters = 100,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return const Result.err(ValidationFailure('Nama menara wajib diisi.'));
    }
    if (totalFloors < 1) {
      return const Result.err(ValidationFailure('Jumlah lantai minimal 1.'));
    }
    final building = Building(
      id: _db.nextId('bldg'),
      name: cleanName,
      totalFloors: totalFloors,
      geofence: GeoFence(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters,
      ),
    );
    _db.buildings.add(building);
    return Result.ok(building);
  }
}
