import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/building_repository.dart';
import '../consent/consent_store.dart';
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
  SessionController(
    this._auth,
    this._buildings, {
    required this._consent,
    Set<UserRole>? allowedRoles,
  }) : allowedRoles = allowedRoles ?? UserRole.values.toSet();

  final AuthRepository _auth;
  final BuildingRepository _buildings;
  final ConsentStore _consent;
  final Set<UserRole> allowedRoles;
  AppUser? _currentUser;
  bool _termsAccepted = false;
  bool _tourSeen = true;

  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  /// Whether this user accepted the terms of service on this device.
  bool get termsAccepted => _termsAccepted;

  /// Whether this user already saw the guided tour on this device.
  bool get tourSeen => _tourSeen;

  Future<void> markTourSeen() async {
    final user = _currentUser;
    if (user == null || _tourSeen) return;
    _tourSeen = true;
    await _consent.markTourSeen(user.id);
  }

  Future<void> acceptTerms() async {
    final user = _currentUser;
    if (user == null) return;
    await _consent.acceptTerms(user.id);
    _termsAccepted = true;
    notifyListeners();
  }

  /// Picks up a login that survived a reload or app restart.
  Future<void> restore() async {
    final user = await _auth.restoreSession();
    if (user == null || _currentUser != null) return;
    if (!allowedRoles.contains(user.role)) {
      await _auth.signOut();
      return;
    }
    _termsAccepted = await _consent.hasAcceptedTerms(user.id);
    _tourSeen = await _consent.hasSeenTour(user.id);
    _currentUser = user;
    notifyListeners();
  }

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
  Future<Result<AppUser>> _accept(Result<AppUser> result) async {
    if (result case Ok(:final value)) {
      if (!allowedRoles.contains(value.role)) {
        await _auth.signOut();
        return const Result.err(PermissionDenied(AppStrings.webOnlyAccount));
      }
      _termsAccepted = await _consent.hasAcceptedTerms(value.id);
      _tourSeen = await _consent.hasSeenTour(value.id);
      _currentUser = value;
      notifyListeners();
    }
    return result;
  }

  Future<Result<AppUser>> changePassword(String newPassword) async {
    final user = _currentUser;
    if (user == null) return const Result.err(PermissionDenied());
    final result = await _auth.changePassword(
      user: user,
      newPassword: newPassword,
    );
    if (result case Ok(:final value)) {
      _currentUser = value;
      notifyListeners();
    }
    return result;
  }

  Future<Result<AppUser>> updateProfile({
    required String name,
    String? phone,
    String? avatarUrl,
  }) async {
    final user = _currentUser;
    if (user == null) return const Result.err(PermissionDenied());
    final result = await _auth.updateProfile(
      user: user,
      name: name,
      phone: phone,
      avatarUrl: avatarUrl,
    );
    if (result case Ok(:final value)) {
      _currentUser = value;
      notifyListeners();
    }
    return result;
  }

  /// Refreshes the current user's profile (for example, to detect an HR
  /// password-reset request on mobile).
  Future<void> refreshCurrentUser() async {
    final user = _currentUser;
    if (user == null) return;
    if (await _auth.refreshUser(user) case Ok(:final value)) {
      if (value.mustChangePassword != user.mustChangePassword ||
          value.passwordResetRequestedAt != user.passwordResetRequestedAt) {
        _currentUser = value;
        notifyListeners();
      }
    }
  }

  /// Building admin: work in another managed building. The user is reloaded
  /// so every screen that reads [currentUser] sees the new building id.
  Future<Result<void>> switchBuilding(String buildingId) async {
    final user = _currentUser;
    if (user == null) return const Result.err(PermissionDenied());
    final switched = await _buildings.switchBuilding(user, buildingId);
    if (switched is Err<void>) return switched;
    final refreshed = await _auth.refreshUser(user);
    if (refreshed case Ok(:final value)) {
      _currentUser = value;
      notifyListeners();
      return const Result.ok(null);
    }
    return Result.err((refreshed as Err<AppUser>).failure);
  }

  /// Bumped when a managed building is renamed or added, so the sidebar
  /// switcher reloads its names.
  int buildingsVersion = 0;

  void buildingsChanged() {
    buildingsVersion++;
    notifyListeners();
  }

  Future<void> signOut() async {
    _currentUser = null;
    _termsAccepted = false;
    notifyListeners();
    await _auth.signOut();
  }
}
