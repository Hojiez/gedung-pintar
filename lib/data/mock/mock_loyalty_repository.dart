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
}
