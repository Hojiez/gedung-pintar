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

  @override
  Future<Result<ServiceItem>> createService(
    AppUser requester, {
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return const Result.err(
        ValidationFailure('Nama produk/layanan wajib diisi.'),
      );
    }
    if (priceRupiah < 0) {
      return const Result.err(
        ValidationFailure('Harga tidak boleh negatif.'),
      );
    }
    final item = ServiceItem(
      id: _db.nextId('svc'),
      buildingId: requester.buildingId,
      name: cleanName,
      priceRupiah: priceRupiah,
      category: category,
    );
    _db.services.add(item);
    return Result.ok(item);
  }

  @override
  Future<Result<ServiceItem>> updateService(
    AppUser requester, {
    required String id,
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return const Result.err(
        ValidationFailure('Nama produk/layanan wajib diisi.'),
      );
    }
    if (priceRupiah < 0) {
      return const Result.err(ValidationFailure('Harga tidak boleh negatif.'));
    }
    // Only products of the admin's own building can be edited.
    final index = _db.services.indexWhere(
      (s) => s.id == id && s.buildingId == requester.buildingId,
    );
    if (index == -1) {
      return const Result.err(NotFound('Produk tidak ditemukan di gedung ini.'));
    }
    final updated = ServiceItem(
      id: id,
      buildingId: requester.buildingId,
      name: cleanName,
      priceRupiah: priceRupiah,
      category: category,
    );
    _db.services[index] = updated;
    return Result.ok(updated);
  }
}
