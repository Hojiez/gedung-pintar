import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/loyalty/streak.dart';
import '../../../../core/platform/location_service.dart';
import '../../../../core/result.dart';
import '../../../../core/utils/dates.dart';
import '../../../../data/repositories/attendance_repository.dart';
import '../../../../data/repositories/company_repository.dart';
import '../../../../data/repositories/loyalty_repository.dart';
import '../../../../models/app_user.dart';
import '../../../../models/attendance_record.dart';
import '../../../../models/company.dart';
import '../../../../models/loyalty_transaction.dart';

/// State and actions for the employee's Beranda.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this.user,
    required this._loyalty,
    required this._attendance,
    required this._companies,
    required this._location,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now {
    // Refresh the balance when points change elsewhere (e.g. an order).
    _pointsSubscription = _loyalty.changes.listen((_) => _loadPoints());
  }

  static const recentLimit = 5;

  final AppUser user;
  final LoyaltyRepository _loyalty;
  final AttendanceRepository _attendance;
  final CompanyRepository _companies;
  final LocationService _location;
  final DateTime Function() _now;
  late final StreamSubscription<void> _pointsSubscription;
  bool _disposed = false;

  bool isLoading = false;
  AppFailure? loadError;

  int points = 0;
  List<LoyaltyTransaction> recentTransactions = const [];
  Company? company;

  /// Today's check-in, or null if the user has not checked in yet.
  AttendanceRecord? todayCheckIn;
  bool isCheckingIn = false;
  AppFailure? checkInError;

  StreakStatus? streak;

  bool get hasCheckedInToday => todayCheckIn != null;

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    // Independent requests run at the same time.
    await Future.wait([
      _loadPoints(notify: false),
      _loadCompany(),
      _loadTodayCheckIn(),
      _loadStreak(),
    ]);
    isLoading = false;
    _notify();
  }

  /// [verifyFace] runs after the location is known and before the check-in
  /// is recorded; return false to stop.
  Future<void> checkIn({Future<bool> Function()? verifyFace}) async {
    if (isCheckingIn || hasCheckedInToday) return;
    isCheckingIn = true;
    checkInError = null;
    _notify();
    
    final pos = await _location.getCurrentPosition();
    
    // If location is null, it means permission denied or unavailable
    if (pos == null) {
      checkInError = const ValidationFailure(
        'Lokasi diperlukan untuk absen. Mohon izinkan akses lokasi di browser atau aplikasi Anda.',
      );
      isCheckingIn = false;
      _notify();
      return;
    }
    
    if (verifyFace != null && !await verifyFace()) {
      checkInError = const ValidationFailure(AppStrings.faceCancelled);
      isCheckingIn = false;
      _notify();
      return;
    }

    switch (await _attendance.checkIn(
      user,
      latitude: pos.latitude,
      longitude: pos.longitude,
    )) {
      case Ok(:final value):
        todayCheckIn = value;
        await _loadStreak(); // the bonus may have been added
      case Err(:final failure):
        checkInError = failure;
    }
    isCheckingIn = false;
    _notify();
  }

  /// Demo only: resets today's check-in so the user can try again.
  Future<void> resetTodayAttendance() async {
    if (isCheckingIn || !hasCheckedInToday) return;
    isCheckingIn = true;
    _notify();
    switch (await _attendance.resetTodayAttendance(user, user.id)) {
      case Ok():
        todayCheckIn = null;
        checkInError = null;
        await _loadStreak(); // today no longer counts toward the week
      case Err(:final failure):
        checkInError = failure;
    }
    isCheckingIn = false;
    _notify();
  }

  /// Reloads check-in, streak and points without the loading spinner (pull
  /// to refresh), e.g. after HR reset this user's attendance.
  Future<void> refresh() async {
    await Future.wait([
      _loadPoints(notify: false),
      _loadTodayCheckIn(),
      _loadStreak(),
    ]);
    _notify();
  }

  Future<void> _loadPoints({bool notify = true}) async {
    final (account, history) = await (
      _loyalty.getMyAccount(user),
      _loyalty.listMyTransactions(user),
    ).wait;
    switch (account) {
      case Ok(:final value):
        points = value.points;
      case Err(:final failure):
        loadError = failure;
    }
    if (history case Ok(:final value)) {
      recentTransactions = value.take(recentLimit).toList();
    }
    if (notify) _notify();
  }

  Future<void> _loadStreak() async {
    if (await _attendance.getMyStreak(user) case Ok(:final value)) {
      streak = value;
    }
  }

  Future<void> _loadCompany() async {
    if (await _companies.getMyCompany(user) case Ok(:final value)) {
      company = value;
    }
  }

  Future<void> _loadTodayCheckIn() async {
    if (await _attendance.listMyAttendance(user) case Ok(:final value)) {
      final now = _now();
      todayCheckIn = value
          .where((a) => isSameDay(a.checkInAt, now))
          .firstOrNull;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _pointsSubscription.cancel();
    super.dispose();
  }
}
