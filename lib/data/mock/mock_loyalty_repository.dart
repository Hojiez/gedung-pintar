import '../../core/loyalty/loyalty_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../repositories/loyalty_repository.dart';
import 'mock_database.dart';

class MockLoyaltyRepository implements LoyaltyRepository {
  MockLoyaltyRepository(this._db);
  final MockDatabase _db;

  @override
  Stream<void> get changes => _db.changes.where((table) => table == 'loyalty');

  @override
  Future<Result<LoyaltyAccount>> getMyAccount(AppUser requester) async {
    await _db.simulateLatency();
    final account = _db.loyaltyAccounts[requester.id];
    return account == null
        ? const Result.err(NotFound('Akun poin tidak ditemukan.'))
        : Result.ok(account);
  }

  @override
  Future<Result<List<LoyaltyTransaction>>> listMyTransactions(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    final list =
        _db.loyaltyTransactions.where((t) => t.userId == requester.id).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Result.ok(List.unmodifiable(list));
  }

  @override
  Future<Result<List<EmployeePointSummary>>> listBuildingEmployeePoints(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final companiesById = {
      for (final c in _db.companies) c.id: c.name,
    };
    final list = [
      for (final u in _db.users)
        if (u.buildingId == requester.buildingId &&
            u.role == UserRole.employee)
          EmployeePointSummary(
            userId: u.id,
            name: u.name,
            email: u.email,
            employeeNumber: u.employeeNumber,
            companyId: u.companyId,
            companyName: companiesById[u.companyId] ?? '',
            points: _db.loyaltyAccounts[u.id]?.points ?? 0,
          ),
    ]..sort((a, b) {
      final byCompany = a.companyName.compareTo(b.companyName);
      if (byCompany != 0) return byCompany;
      return (a.employeeNumber ?? a.name).compareTo(b.employeeNumber ?? b.name);
    });
    return Result.ok(List.unmodifiable(list));
  }

  @override
  Future<Result<int>> adjustEmployeePoints({
    required AppUser requester,
    required String employeeId,
    required PointAdjustmentMode mode,
    required int amount,
    required String reason,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) {
      return const Result.err(ValidationFailure('Alasan wajib diisi.'));
    }
    final target = _db.users.where((u) => u.id == employeeId).firstOrNull;
    if (target == null ||
        target.role != UserRole.employee ||
        target.buildingId != requester.buildingId) {
      return const Result.err(NotFound('Karyawan tidak ditemukan.'));
    }
    final account = _db.loyaltyAccounts[employeeId];
    if (account == null) {
      return const Result.err(NotFound('Akun poin tidak ditemukan.'));
    }

    final int delta;
    switch (mode) {
      case PointAdjustmentMode.add:
        if (amount <= 0) {
          return const Result.err(
            ValidationFailure('Jumlah poin harus lebih dari 0.'),
          );
        }
        delta = amount;
      case PointAdjustmentMode.subtract:
        if (amount <= 0) {
          return const Result.err(
            ValidationFailure('Jumlah poin harus lebih dari 0.'),
          );
        }
        delta = -amount;
      case PointAdjustmentMode.set:
        if (amount < 0) {
          return const Result.err(
            ValidationFailure('Target poin tidak boleh kurang dari 0.'),
          );
        }
        delta = amount - account.points;
    }

    final nextPoints = account.points + delta;
    if (nextPoints < 0) {
      return const Result.err(
        ValidationFailure('Poin tidak boleh kurang dari 0.'),
      );
    }

    if (delta != 0) {
      _db.loyaltyAccounts[employeeId] = account.copyWith(points: nextPoints);
      _db.loyaltyTransactions.add(
        LoyaltyTransaction(
          userId: employeeId,
          amount: delta,
          reason: cleanReason,
          createdAt: _db.now(),
        ),
      );
      _db.markChanged('loyalty');
    }
    return Result.ok(nextPoints);
  }
}
