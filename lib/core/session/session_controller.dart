import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import '../../models/app_user.dart';
import '../result.dart';

/// Holds who is logged in. The single source of truth for the current user.
///
/// Screens read [currentUser] and pass it to repositories, so every query is
/// scoped to that user's company or building. The router listens to this
/// object and redirects when the user logs in or out.
class SessionController extends ChangeNotifier {
  SessionController(this._auth);

  final AuthRepository _auth;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  Future<Result<AppUser>> signInAs(String userId) async {
    final result = await _auth.signInAs(userId);
    if (result case Ok(:final value)) {
      _currentUser = value;
      notifyListeners();
    }
    return result;
  }

  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final result = await _auth.signInWithEmail(
      email: email,
      password: password,
    );
    if (result case Ok(:final value)) {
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
