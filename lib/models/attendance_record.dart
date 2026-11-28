/// One check-in. Phase 1 has no GPS or face check; the button just records
/// the time. [companyId] and [buildingId] are stored so attendance can be
/// filtered by tenant.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.companyId,
    required this.buildingId,
    required this.checkInAt,
  });

  final String id;
  final String userId;
  final String companyId;
  final String buildingId;
  final DateTime checkInAt;
}
