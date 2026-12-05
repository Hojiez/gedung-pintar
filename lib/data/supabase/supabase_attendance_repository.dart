import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/loyalty/streak.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';
import '../repositories/attendance_repository.dart';
import 'supabase_support.dart';

class SupabaseAttendanceRepository implements AttendanceRepository {
  SupabaseAttendanceRepository(
    this._client,
    this._changes, {
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final SupabaseClient _client;
  final PointsChanges _changes;
  final DateTime Function() _now;

  /// The database function records today and adds any streak bonus.
  @override
  Future<Result<AttendanceRecord>> checkIn(AppUser requester) async {
    if (requester.companyId == null) {
      return const Result.err(PermissionDenied());
    }
    final result = await guard(() async {
      final id = await _client.rpc('check_in');
      return attendanceFromRow(
        await _client.from('attendance').select().eq('id', id).single(),
      );
    });
    // A streak bonus may have been added.
    if (result is Ok) _changes.notify();
    return result;
  }

  @override
  Future<Result<List<AttendanceRecord>>> listMyAttendance(AppUser requester) =>
      guard(
        () async => _list(
          await _client
              .from('attendance')
              .select()
              .eq('user_id', requester.id)
              .order('check_in_at', ascending: false)
              .limit(200),
        ),
      );

  @override
  Future<Result<List<AttendanceRecord>>> listMyCompanyAttendance(
    AppUser requester,
  ) async {
    final companyId = requester.companyId;
    if (requester.role != UserRole.hr || companyId == null) {
      return const Result.err(PermissionDenied());
    }
    return guard(
      () async => _list(
        await _client
            .from('attendance')
            .select()
            .eq('company_id', companyId)
            .order('check_in_at', ascending: false)
            .limit(500),
      ),
    );
  }

  /// Same calculation as the database (Monday to Friday weeks); the
  /// database alone decides the bonus points.
  @override
  Future<Result<StreakStatus>> getMyStreak(AppUser requester) async =>
      switch (await listMyAttendance(requester)) {
        Ok(:final value) => Result.ok(
          computeStreak(value.map((a) => a.checkInAt), _now()),
        ),
        Err(:final failure) => Result.err(failure),
      };

  List<AttendanceRecord> _list(List<Row> rows) => [
    for (final r in rows) attendanceFromRow(r),
  ];
}
