import '../../core/result.dart';
import '../../models/app_user.dart';
import '../repositories/auth_repository.dart';
import 'mock_database.dart';
import 'mock_seed.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<List<AppUser>>> listDemoUsers() async {
    await _db.simulateLatency();
    final users = demoLoginUserIds
        .map((id) => _db.users.where((u) => u.id == id).firstOrNull)
        .nonNulls
        .toList();
    return Result.ok(users);
  }

  @override
  Future<Result<AppUser>> signInAs(String userId) async {
    await _db.simulateLatency();
    final user = _db.users.where((u) => u.id == userId).firstOrNull;
    return user == null
        ? const Result.err(NotFound('Akun tidak ditemukan.'))
        : Result.ok(user);
  }
}
