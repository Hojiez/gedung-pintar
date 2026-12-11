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

  /// Updates the current user's password and clears any mandatory password
  /// change / HR reset request flags.
  Future<Result<AppUser>> changePassword({
    required AppUser user,
    required String newPassword,
  });

  /// Refreshes the user's profile from the backend (e.g., to pick up an HR
  /// password-reset notification).
  Future<Result<AppUser>> refreshUser(AppUser user);

  /// Updates the logged-in user's name, optional phone, and optional avatar URL.
  Future<Result<AppUser>> updateProfile({
    required AppUser user,
    required String name,
    String? phone,
    String? avatarUrl,
  });

  Future<void> signOut();
}
