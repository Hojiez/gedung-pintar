import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, per user and per device, that the terms of service were
/// accepted. Nothing leaves the phone.
abstract interface class ConsentStore {
  Future<bool> hasAcceptedTerms(String userId);
  Future<void> acceptTerms(String userId);
  Future<bool> hasSeenTour(String userId);
  Future<void> markTourSeen(String userId);
}

class PrefsConsentStore implements ConsentStore {
  static String _key(String userId) => 'terms_accepted_$userId';

  @override
  Future<bool> hasAcceptedTerms(String userId) async =>
      (await SharedPreferences.getInstance()).getBool(_key(userId)) ?? false;

  @override
  Future<void> acceptTerms(String userId) async =>
      (await SharedPreferences.getInstance()).setBool(_key(userId), true);

  static String _tourKey(String userId) => 'tour_seen_$userId';

  @override
  Future<bool> hasSeenTour(String userId) async =>
      (await SharedPreferences.getInstance()).getBool(_tourKey(userId)) ??
      false;

  @override
  Future<void> markTourSeen(String userId) async =>
      (await SharedPreferences.getInstance()).setBool(_tourKey(userId), true);
}

/// In-memory store for tests.
class MemoryConsentStore implements ConsentStore {
  MemoryConsentStore({this.acceptedByDefault = false, bool? tourSeenByDefault})
    : tourSeenByDefault = tourSeenByDefault ?? acceptedByDefault;

  final bool acceptedByDefault;
  final bool tourSeenByDefault;
  final _accepted = <String>{};
  final _toured = <String>{};

  @override
  Future<bool> hasAcceptedTerms(String userId) async =>
      acceptedByDefault || _accepted.contains(userId);

  @override
  Future<void> acceptTerms(String userId) async => _accepted.add(userId);

  @override
  Future<bool> hasSeenTour(String userId) async =>
      tourSeenByDefault || _toured.contains(userId);

  @override
  Future<void> markTourSeen(String userId) async => _toured.add(userId);
}
