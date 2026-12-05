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

  @override
  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _db.simulateLatency();
    final key = email.trim().toLowerCase();
    final user = _db.users.where((u) => u.email == key).firstOrNull;
    // Same message for a wrong email and a wrong password, so the login
    // form does not reveal which emails exist.
    if (user == null || _db.passwords[key] != password) {
      return const Result.err(ValidationFailure('Email atau password salah.'));
    }
    return Result.ok(user);
  }

  /// Mock data lives in memory, so nothing survives a restart.
  @override
  Future<AppUser?> restoreSession() async => null;

  @override
  Future<void> signOut() async {}
}
