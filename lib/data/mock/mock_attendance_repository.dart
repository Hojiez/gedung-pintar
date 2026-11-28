import '../../core/result.dart';
import '../../core/utils/dates.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';
import '../repositories/attendance_repository.dart';
import 'mock_database.dart';

class MockAttendanceRepository implements AttendanceRepository {
  MockAttendanceRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<AttendanceRecord>> checkIn(AppUser requester) async {
    await _db.simulateLatency();
    final companyId = requester.companyId;
    if (companyId == null) return const Result.err(PermissionDenied());
    final now = _db.now();
    final alreadyToday = _db.attendance.any(
      (a) => a.userId == requester.id && isSameDay(a.checkInAt, now),
    );
    if (alreadyToday) {
      return const Result.err(ValidationFailure('Anda sudah absen hari ini.'));
    }
    final record = AttendanceRecord(
      id: _db.nextId('att'),
      userId: requester.id,
      companyId: companyId,
      buildingId: requester.buildingId,
      checkInAt: now,
    );
    _db
      ..attendance.add(record)
      ..markChanged('attendance');
    return Result.ok(record);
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

  List<AttendanceRecord> _sorted(Iterable<AttendanceRecord> records) =>
      List.unmodifiable(
        records.toList()..sort((a, b) => b.checkInAt.compareTo(a.checkInAt)),
      );
}
