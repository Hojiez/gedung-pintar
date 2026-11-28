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
  Future<Result<AttendanceRecord>> checkIn(AppUser requester) async {
    await _db.simulateLatency();
    if (requester.companyId == null) {
      return const Result.err(PermissionDenied());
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
