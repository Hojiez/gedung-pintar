import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/employee_draft.dart';

/// Employees are always read and written inside the requester's company.
/// The company is taken from [requester], never from a parameter, so an HR
/// user cannot reach another company's employees.
abstract interface class EmployeeRepository {
  /// Employees of the requester's company. HR only.
  Future<Result<List<AppUser>>> listMyCompanyEmployees(AppUser requester);

  /// Creates one employee with a temporary password. HR only.
  Future<Result<NewEmployeeAccount>> addEmployee(
    AppUser requester,
    EmployeeDraft draft,
  );

  /// Creates many employees at once (from a CSV file). All or nothing:
  /// if any row is invalid, nothing is saved and [ImportFailure] lists the
  /// bad rows. HR only.
  Future<Result<List<NewEmployeeAccount>>> importEmployees(
    AppUser requester,
    List<EmployeeDraft> drafts,
  );
}
