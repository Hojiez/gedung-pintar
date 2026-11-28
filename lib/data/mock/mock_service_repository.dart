import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/service_item.dart';
import '../repositories/service_repository.dart';
import 'mock_database.dart';

class MockServiceRepository implements ServiceRepository {
  MockServiceRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<List<ServiceItem>>> listServicesInMyBuilding(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    final list = _db.services
        .where((s) => s.buildingId == requester.buildingId)
        .toList();
    return Result.ok(List.unmodifiable(list));
  }
}
