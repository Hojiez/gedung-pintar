import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import '../constants/app_strings.dart';
import '../../models/app_user.dart';
import '../result.dart';

/// Holds who is logged in. The single source of truth for the current user.
///
/// Screens read [currentUser] and pass it to repositories, so every query is
/// scoped to that user's company or building. The router listens to this
/// object and redirects when the user logs in or out.
///
/// [allowedRoles] limits who may log in on this build: the mobile app is
/// for employees only, the web app for every role.
class SessionController extends ChangeNotifier {
  SessionController(this._auth, {Set<UserRole>? allowedRoles})
    : allowedRoles = allowedRoles ?? UserRole.values.toSet();

  final AuthRepository _auth;
  final Set<UserRole> allowedRoles;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  Future<Result<AppUser>> signInAs(String userId) async =>
      _accept(await _auth.signInAs(userId));

  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _accept(
      await _auth.signInWithEmail(email: email, password: password),
    );
  }

  /// Logs the user in if their role may use this build.
  Result<AppUser> _accept(Result<AppUser> result) {
    if (result case Ok(:final value)) {
      if (!allowedRoles.contains(value.role)) {
        return const Result.err(PermissionDenied(AppStrings.webOnlyAccount));
      }
      _currentUser = value;
      notifyListeners();
    }
    return result;
  }

  void signOut() {
    _currentUser = null;
    notifyListeners();
  }
}
