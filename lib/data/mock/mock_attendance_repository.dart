import 'dart:math';

import '../../core/loyalty/loyalty_rules.dart';
import '../../core/loyalty/streak.dart';
import '../../core/result.dart';
import '../../core/utils/dates.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';
import '../../models/loyalty_transaction.dart';
import '../repositories/attendance_repository.dart';
import 'mock_database.dart';

class MockAttendanceRepository implements AttendanceRepository {
  MockAttendanceRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<AttendanceRecord>> checkIn(
    AppUser requester, {
    double? latitude,
    double? longitude,
  }) async {
    await _db.simulateLatency();
    if (requester.companyId == null) {
      return const Result.err(PermissionDenied());
    }
    if (latitude != null && longitude != null) {
      final building = _db.buildings
          .where((b) => b.id == requester.buildingId)
          .firstOrNull;
      if (building != null) {
        final dist = _distanceMeters(
          latitude,
          longitude,
          building.geofence.latitude,
          building.geofence.longitude,
        );
        if (dist > building.geofence.radiusMeters) {
          return Result.err(
            ValidationFailure(
              'Anda berada di luar area gedung (${dist.round()} m, maksimal ${building.geofence.radiusMeters.round()} m).',
            ),
          );
        }
      }
    }
    final now = _db.now();
    final alreadyToday = _db.attendance.any(
      (a) => a.userId == requester.id && isSameDay(a.checkInAt, now),
    );
    if (alreadyToday) {
      return const Result.err(ValidationFailure('Anda sudah absen hari ini.'));
    }
    return Result.ok(recordCheckIn(requester, now));
  }

  static double _distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLng = (lng2 - lng1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLng / 2) *
            sin(dLng / 2);
    return 2 * r * asin(sqrt(a));
  }

  /// Saves a check-in at [at] and adds the streak bonus when it completes
  /// the week. Also used by the seed data. With Supabase this logic runs in
  /// a database function, so the app cannot award itself points.
  AttendanceRecord recordCheckIn(AppUser user, DateTime at) {
    final record = AttendanceRecord(
      id: _db.nextId('att'),
      userId: user.id,
      companyId: user.companyId!,
      buildingId: user.buildingId,
      checkInAt: at,
    );
    _db.attendance.add(record);

    final streak = computeStreak(_myCheckIns(user), at);
    final completedThisWeekNow =
        at.weekday <= DateTime.friday &&
        streak.daysThisWeek == LoyaltyRules.workdaysPerWeek;
    final account = _db.loyaltyAccounts[user.id];
    if (completedThisWeekNow && account != null) {
      final bonus = LoyaltyRules.streakBonus(streak.weeksInRow);
      _db.loyaltyAccounts[user.id] = account.copyWith(
        points: account.points + bonus,
      );
      _db.loyaltyTransactions.add(
        LoyaltyTransaction(
          userId: user.id,
          amount: bonus,
          reason: 'Bonus streak minggu ke-${streak.weeksInRow}',
          createdAt: at,
        ),
      );
      _db.markChanged('loyalty');
    }
    _db.markChanged('attendance');
    return record;
  }

  @override
  Future<Result<StreakStatus>> getMyStreak(AppUser requester) async {
    await _db.simulateLatency();
    return Result.ok(computeStreak(_myCheckIns(requester), _db.now()));
  }

  @override
  Future<Result<void>> resetTodayAttendance(
    AppUser requester,
    String employeeId,
  ) async {
    await _db.simulateLatency();
    // HR for their company's employees, or an employee for themselves (demo).
    final isHr = requester.role == UserRole.hr && requester.companyId != null;
    if (!isHr && requester.id != employeeId) {
      return const Result.err(PermissionDenied());
    }
    final now = _db.now();
    _db.attendance.removeWhere(
      (a) => a.userId == employeeId && isSameDay(a.checkInAt, now),
    );
    return const Result.ok(null);
  }

  @override
  Future<Result<List<AttendanceRecord>>> listMyAttendance(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    return Result.ok(
      _sorted(_db.attendance.where((a) => a.userId == requester.id)),
    );
  }

  @override
  Future<Result<List<AttendanceRecord>>> listMyCompanyAttendance(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    final companyId = requester.companyId;
    if (requester.role != UserRole.hr || companyId == null) {
      return const Result.err(PermissionDenied());
    }
    return Result.ok(
      _sorted(_db.attendance.where((a) => a.companyId == companyId)),
    );
  }

  Iterable<DateTime> _myCheckIns(AppUser user) =>
      _db.attendance.where((a) => a.userId == user.id).map((a) => a.checkInAt);

  List<AttendanceRecord> _sorted(Iterable<AttendanceRecord> records) =>
      List.unmodifiable(
        records.toList()..sort((a, b) => b.checkInAt.compareTo(a.checkInAt)),
      );
}
