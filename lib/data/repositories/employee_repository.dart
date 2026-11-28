import '../../core/result.dart';
import '../../models/app_user.dart';

/// Employees are always read and written inside the requester's company.
/// The company is taken from [requester], never from a parameter, so an HR
/// user cannot reach another company's employees.
abstract interface class EmployeeRepository {
  /// Employees of the requester's company. HR only.
  Future<Result<List<AppUser>>> listMyCompanyEmployees(AppUser requester);

  /// Creates an employee in the requester's company. HR only.
  Future<Result<AppUser>> addEmployee(
    AppUser requester, {
    required String name,
  });
}
