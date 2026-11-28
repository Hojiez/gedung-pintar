import '../../core/result.dart';
import '../../models/app_user.dart';

/// Signs a user in.
/// Phase 1: pick a demo user from a list. Later: Supabase Auth.
abstract interface class AuthRepository {
  /// Demo accounts shown on the login screen. Mock only.
  Future<Result<List<AppUser>>> listDemoUsers();

  Future<Result<AppUser>> signInAs(String userId);
}
