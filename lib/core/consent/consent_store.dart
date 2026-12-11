import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, per user and per device, that the terms of service were
/// accepted. Nothing leaves the phone.
abstract interface class ConsentStore {
  Future<bool> hasAcceptedTerms(String userId);
  Future<void> acceptTerms(String userId);
}

class PrefsConsentStore implements ConsentStore {
  static String _key(String userId) => 'terms_accepted_$userId';

  @override
  Future<bool> hasAcceptedTerms(String userId) async =>
      (await SharedPreferences.getInstance()).getBool(_key(userId)) ?? false;

  @override
  Future<void> acceptTerms(String userId) async =>
      (await SharedPreferences.getInstance()).setBool(_key(userId), true);
}

/// In-memory store for tests.
class MemoryConsentStore implements ConsentStore {
  MemoryConsentStore({this.acceptedByDefault = false});

  final bool acceptedByDefault;
  final _accepted = <String>{};

  @override
  Future<bool> hasAcceptedTerms(String userId) async =>
      acceptedByDefault || _accepted.contains(userId);

  @override
  Future<void> acceptTerms(String userId) async => _accepted.add(userId);
}
