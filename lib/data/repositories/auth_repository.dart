import '../../core/result.dart';
import '../../models/app_user.dart';

/// Signs a user in: mock data in tests, Supabase Auth in the app.
abstract interface class AuthRepository {
  /// Demo accounts shown on the login screen.
  Future<Result<List<AppUser>>> listDemoUsers();

  /// Logs in as one of [listDemoUsers] (with the demo password).
  Future<Result<AppUser>> signInAs(String userId);

  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  });

  /// The user still logged in from last time (e.g. after reloading the
  /// page), or null.
  Future<AppUser?> restoreSession();

  Future<void> signOut();
}
