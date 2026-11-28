import '../../core/result.dart';
import '../../models/app_user.dart';
import '../repositories/employee_repository.dart';
import 'mock_database.dart';

class MockEmployeeRepository implements EmployeeRepository {
  MockEmployeeRepository(this._db);
  final MockDatabase _db;

  static const maxNameLength = 60;

  @override
  Future<Result<List<AppUser>>> listMyCompanyEmployees(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    final companyId = requester.companyId;
    if (requester.role != UserRole.hr || companyId == null) {
      return const Result.err(PermissionDenied());
    }
    final employees = _db.users
        .where((u) => u.companyId == companyId && u.role == UserRole.employee)
        .toList();
    return Result.ok(List.unmodifiable(employees));
  }

  @override
  Future<Result<AppUser>> addEmployee(
    AppUser requester, {
    required String name,
  }) async {
    await _db.simulateLatency();
    final companyId = requester.companyId;
    if (requester.role != UserRole.hr || companyId == null) {
      return const Result.err(PermissionDenied());
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Result.err(ValidationFailure('Nama wajib diisi.'));
    }
    if (trimmed.length > maxNameLength) {
      return const Result.err(
        ValidationFailure('Nama maksimal $maxNameLength karakter.'),
      );
    }

    // Company and building always come from the HR user, not from the form.
    final employee = AppUser(
      id: _db.nextId('user'),
      buildingId: requester.buildingId,
      companyId: companyId,
      role: UserRole.employee,
      name: trimmed,
    );
    _db.users.add(employee);
    return Result.ok(employee);
  }
}
