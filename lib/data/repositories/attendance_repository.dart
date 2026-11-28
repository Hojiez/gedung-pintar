import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';

abstract interface class AttendanceRepository {
  /// Records a check-in now. Phase 1 placeholder: no GPS or face check.
  /// Fails if the requester already checked in today.
  Future<Result<AttendanceRecord>> checkIn(AppUser requester);

  /// The requester's own check-ins. Newest first.
  Future<Result<List<AttendanceRecord>>> listMyAttendance(AppUser requester);

  /// All check-ins in the requester's company. HR only. Newest first.
  Future<Result<List<AttendanceRecord>>> listMyCompanyAttendance(
    AppUser requester,
  );
}
