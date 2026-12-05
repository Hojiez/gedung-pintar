import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/company_repository.dart';
import '../../../models/app_user.dart';

/// A demo account as shown on a login card.
class DemoAccount {
  const DemoAccount({required this.user, this.companyName});

  final AppUser user;

  /// Null for the building admin.
  final String? companyName;
}

/// Logic and state for the login screen. The screen only draws this state.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({
    required this._auth,
    required this._companies,
    required this._session,
  });

  final AuthRepository _auth;
  final CompanyRepository _companies;
  final SessionController _session;

  bool isLoading = false;
  AppFailure? loadError;
  AppFailure? signInError;
  List<DemoAccount> accounts = const [];

  /// The account currently being signed in, to show a spinner on its card.
  String? signingInUserId;

  bool _disposed = false;

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();

    switch (await _auth.listDemoUsers()) {
      case Err(:final failure):
        loadError = failure;
      case Ok(:final value):
        accounts = [
          for (final user in value)
            if (_session.allowedRoles.contains(user.role))
              DemoAccount(user: user, companyName: await _companyNameOf(user)),
        ];
    }
    isLoading = false;
    _notify();
  }

  Future<void> signIn(AppUser user) async {
    if (signingInUserId != null) return; // ignore double taps
    signingInUserId = user.id;
    signInError = null;
    _notify();

    final result = await _session.signInAs(user.id);
    // On success the router leaves this screen; nothing else to do.
    if (result case Err(:final failure)) signInError = failure;
    signingInUserId = null;
    _notify();
  }

  bool isEmailSigningIn = false;

  Future<void> signInWithEmail(String email, String password) async {
    if (isEmailSigningIn) return;
    isEmailSigningIn = true;
    signInError = null;
    _notify();
    final result = await _session.signInWithEmail(
      email: email,
      password: password,
    );
    if (result case Err(:final failure)) signInError = failure;
    isEmailSigningIn = false;
    _notify();
  }

  Future<String?> _companyNameOf(AppUser user) async {
    if (user.companyId == null) return null;
    return switch (await _companies.getMyCompany(user)) {
      Ok(:final value) => value.name,
      Err() => null,
    };
  }

  /// The screen may already be gone after a successful login.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
