import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';
import '../../models/reward_item.dart';
import '../../models/service_item.dart';
import '../repositories/building_repository.dart';
import 'mock_database.dart';

class MockBuildingRepository implements BuildingRepository {
  MockBuildingRepository(this._db);
  final MockDatabase _db;

  Building? _find(String id) =>
      _db.buildings.where((b) => b.id == id).firstOrNull;

  bool _manages(AppUser user, String buildingId) =>
      user.role == UserRole.adminGedung &&
      (_db.buildingAdmins[user.id]?.contains(buildingId) ?? false);

  @override
  Future<Result<Building>> getMyBuilding(AppUser requester) async {
    await _db.simulateLatency();
    final building = _find(requester.buildingId);
    return building == null
        ? const Result.err(NotFound())
        : Result.ok(building);
  }

  @override
  Future<Result<List<Building>>> listMyBuildings(AppUser requester) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return Result.ok([
      for (final b in _db.buildings)
        if (_manages(requester, b.id)) b,
    ]);
  }

  @override
  Future<Result<void>> switchBuilding(
    AppUser requester,
    String buildingId,
  ) async {
    await _db.simulateLatency();
    if (!_manages(requester, buildingId)) {
      return const Result.err(PermissionDenied('Anda tidak mengelola gedung ini.'));
    }
    final index = _db.users.indexWhere((u) => u.id == requester.id);
    if (index == -1) return const Result.err(NotFound());
    _db.users[index] = _db.users[index].copyWith(buildingId: buildingId);
    return const Result.ok(null);
  }

  @override
  Future<Result<Building>> updateBuilding(
    AppUser requester, {
    required String id,
    required String name,
    required int totalFloors,
    required GeoFence geofence,
  }) async {
    await _db.simulateLatency();
    if (!_manages(requester, id)) {
      return const Result.err(PermissionDenied('Anda tidak mengelola gedung ini.'));
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return const Result.err(ValidationFailure('Nama gedung wajib diisi.'));
    }
    if (totalFloors < 1) {
      return const Result.err(ValidationFailure('Jumlah lantai minimal 1.'));
    }
    if (geofence.radiusMeters <= 0) {
      return const Result.err(
        ValidationFailure('Radius harus lebih dari 0 meter.'),
      );
    }
    // Same rule as the database: no company may be left on a missing floor.
    final topFloor = [
      for (final c in _db.companies)
        if (c.buildingId == id) ...c.floors,
    ].fold<int>(0, (a, b) => a > b ? a : b);
    if (totalFloors < topFloor) {
      return Result.err(
        ValidationFailure(
          'Ada perusahaan di lantai $topFloor. Jumlah lantai minimal $topFloor.',
        ),
      );
    }
    final index = _db.buildings.indexWhere((b) => b.id == id);
    if (index == -1) return const Result.err(NotFound());
    final updated = _db.buildings[index].copyWith(
      name: cleanName,
      totalFloors: totalFloors,
      geofence: geofence,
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
    String? copyCatalogFrom,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return const Result.err(ValidationFailure('Nama gedung wajib diisi.'));
    }
    if (totalFloors < 1) {
      return const Result.err(ValidationFailure('Jumlah lantai minimal 1.'));
    }
    if (copyCatalogFrom != null && !_manages(requester, copyCatalogFrom)) {
      return const Result.err(
        PermissionDenied('Anda tidak mengelola gedung sumber.'),
      );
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
    if (copyCatalogFrom != null) {
      for (final s in _db.services.where((s) => s.buildingId == copyCatalogFrom).toList()) {
        _db.services.add(
          ServiceItem(
            id: _db.nextId('svc'),
            buildingId: building.id,
            name: s.name,
            priceRupiah: s.priceRupiah,
            category: s.category,
          ),
        );
      }
      for (final r in _db.rewards.where((r) => r.buildingId == copyCatalogFrom).toList()) {
        _db.rewards.add(
          RewardItem(
            id: _db.nextId('rwd'),
            buildingId: building.id,
            name: r.name,
            description: r.description,
            costPoints: r.costPoints,
            category: r.category,
          ),
        );
      }
    }
    (_db.buildingAdmins[requester.id] ??= {}).add(building.id);
    return Result.ok(building);
  }
}
