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
  Future<Result<AppUser>> changePassword({
    required AppUser user,
    required String newPassword,
  }) async {
    await _db.simulateLatency();
    if (newPassword.length < 6) {
      return const Result.err(
        ValidationFailure('Password minimal 6 karakter.'),
      );
    }
    final index = _db.users.indexWhere((u) => u.id == user.id);
    if (index == -1) return const Result.err(NotFound('Akun tidak ditemukan.'));
    final updated = _db.users[index].copyWith(
      mustChangePassword: false,
      clearPasswordResetRequestedAt: true,
    );
    _db.users[index] = updated;
    _db.passwords[updated.email] = newPassword;
    _db.initialPasswords.remove(updated.id);
    return Result.ok(updated);
  }

  @override
  Future<Result<AppUser>> refreshUser(AppUser user) async {
    await _db.simulateLatency();
    final found = _db.users.where((u) => u.id == user.id).firstOrNull;
    return found == null
        ? const Result.err(NotFound('Akun tidak ditemukan.'))
        : Result.ok(found);
  }

  @override
  Future<Result<AppUser>> updateProfile({
    required AppUser user,
    required String name,
    String? phone,
    String? avatarUrl,
  }) async {
    await _db.simulateLatency();
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      return const Result.err(ValidationFailure('Nama wajib diisi.'));
    }
    if (cleanName.length > 60) {
      return const Result.err(ValidationFailure('Nama maksimal 60 karakter.'));
    }
    final cleanAvatar = avatarUrl?.trim() ?? '';
    if (cleanAvatar.isNotEmpty &&
        !cleanAvatar.startsWith('http://') &&
        !cleanAvatar.startsWith('https://')) {
      return const Result.err(
        ValidationFailure('Link foto profil harus diawali http:// atau https://.'),
      );
    }
    final index = _db.users.indexWhere((u) => u.id == user.id);
    if (index == -1) return const Result.err(NotFound('Akun tidak ditemukan.'));
    final cleanPhone = phone?.trim() ?? '';
    final updated = _db.users[index].copyWith(
      name: cleanName,
      phone: cleanPhone.isEmpty ? null : cleanPhone,
      clearPhone: cleanPhone.isEmpty,
      avatarUrl: cleanAvatar.isEmpty ? null : cleanAvatar,
      clearAvatarUrl: cleanAvatar.isEmpty,
    );
    _db.users[index] = updated;
    return Result.ok(updated);
  }

  @override
  Future<void> signOut() async {}
}
