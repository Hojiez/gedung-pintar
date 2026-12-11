import '../../core/loyalty/streak.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';

abstract interface class AttendanceRepository {
  /// Records a check-in now. When [latitude] and [longitude] are provided,
  /// enforces the building's geofence radius.
  /// Fails if the requester already checked in today.
  /// Completing all 5 workdays of a week adds the streak bonus points.
  Future<Result<AttendanceRecord>> checkIn(
    AppUser requester, {
    double? latitude,
    double? longitude,
  });

  /// The requester's own check-ins. Newest first.
  Future<Result<List<AttendanceRecord>>> listMyAttendance(AppUser requester);

  /// All check-ins in the requester's company. HR only. Newest first.
  Future<Result<List<AttendanceRecord>>> listMyCompanyAttendance(
    AppUser requester,
  );

  /// The requester's weekly streak.
  Future<Result<StreakStatus>> getMyStreak(AppUser requester);

  /// HR only: resets today's check-in for an employee in HR's company.
  Future<Result<void>> resetTodayAttendance(
    AppUser requester,
    String employeeId,
  );
}
