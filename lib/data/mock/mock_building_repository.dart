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
}
