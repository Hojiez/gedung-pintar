import '../../core/result.dart';
import '../../models/app_user.dart';

/// Signs a user in.
/// Phase 1: demo accounts and email + password checked against mock data.
/// Later: Supabase Auth (passwords are then hashed on the server).
abstract interface class AuthRepository {
  /// Demo accounts shown on the login screen. Mock only.
  Future<Result<List<AppUser>>> listDemoUsers();

  Future<Result<AppUser>> signInAs(String userId);

  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  });
}
