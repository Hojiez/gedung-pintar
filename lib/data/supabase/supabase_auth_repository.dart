import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../mock/mock_seed.dart' show demoPassword;
import '../repositories/auth_repository.dart';
import 'supabase_support.dart';

/// Supabase Auth: email + password, checked and hashed on the server.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  /// The demo accounts in supabase/migrations/0002_seed.sql. Their id here
  /// is their email; [signInAs] logs in with the demo password.
  static const _demoAccounts = [
    ('admin@menara-demo.test', 'Admin Gedung Demo', UserRole.adminGedung),
    ('hr@contoh-satu.test', 'HR Demo Satu', UserRole.hr),
    ('a1@contoh-satu.test', 'Karyawan Demo A1', UserRole.employee),
  ];

  @override
  Future<Result<List<AppUser>>> listDemoUsers() async => Result.ok([
    for (final (email, name, role) in _demoAccounts)
      AppUser(
        id: email,
        buildingId: '',
        companyId: null,
        role: role,
        name: name,
        email: email,
      ),
  ]);

  @override
  Future<Result<AppUser>> signInAs(String userId) =>
      signInWithEmail(email: userId, password: demoPassword);

  @override
  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) => guard(() async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    return _profile(response.user!.id);
  });

  @override
  Future<AppUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return switch (await guard(() => _profile(user.id))) {
      Ok(:final value) => value,
      Err() => null,
    };
  }

  @override
  Future<Result<AppUser>> changePassword({
    required AppUser user,
    required String newPassword,
  }) => guard(() async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
    await _client.rpc('complete_password_change');
    return _profile(user.id);
  });

  @override
  Future<Result<AppUser>> refreshUser(AppUser user) =>
      guard(() => _profile(user.id));

  @override
  Future<Result<AppUser>> updateProfile({
    required AppUser user,
    required String name,
    String? phone,
    String? avatarUrl,
  }) => guard(() async {
    await _client.rpc(
      'update_my_profile',
      params: {
        'p_name': name,
        'p_phone': phone,
        'p_avatar_url': avatarUrl,
      },
    );
    return _profile(user.id);
  });

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Offline: the local session is cleared anyway.
    }
  }

  Future<AppUser> _profile(String id) async => userFromRow(
    await _client.from('profiles').select().eq('id', id).single(),
  );
}
