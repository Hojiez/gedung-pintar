import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/company_repository.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/company.dart';
import '../../../models/employee_draft.dart';

/// HR's employee list, adding one employee, and importing many from CSV.
/// Every call passes [user], so the repository only returns and creates
/// employees in HR's own company.
class EmployeeListViewModel extends ChangeNotifier {
  EmployeeListViewModel({
    required this.user,
    required this._employees,
    required this._companies,
    required this._attendance,
  });

  final AppUser user;
  final EmployeeRepository _employees;
  final CompanyRepository _companies;
  final AttendanceRepository _attendance;
  bool _disposed = false;

  bool isLoading = false;
  AppFailure? loadError;
  List<AppUser> employees = const [];
  Company? company;
  bool isSaving = false;

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    final (list, myCompany) = await (
      _employees.listMyCompanyEmployees(user),
      _companies.getMyCompany(user),
    ).wait;
    switch (list) {
      case Ok(:final value):
        employees = value;
      case Err(:final failure):
        loadError = failure;
    }
    if (myCompany case Ok(:final value)) company = value;
    isLoading = false;
    _notify();
  }

  Future<Result<NewEmployeeAccount>> addEmployee(EmployeeDraft draft) =>
      _save(() => _employees.addEmployee(user, draft));

  Future<Result<List<NewEmployeeAccount>>> importEmployees(
    List<EmployeeDraft> drafts,
  ) => _save(() => _employees.importEmployees(user, drafts));

  Future<Result<String?>> getInitialPassword(String employeeId) =>
      _employees.getInitialPassword(user, employeeId);

  Future<Result<void>> requestPasswordReset(String employeeId) =>
      _save(() => _employees.requestPasswordReset(user, employeeId));

  /// HR only: resets today's attendance for an employee.
  Future<Result<void>> resetAttendance(String employeeId) =>
      _save(() => _attendance.resetTodayAttendance(user, employeeId));

  /// Runs a save, then refreshes the list if it worked.
  Future<Result<T>> _save<T>(Future<Result<T>> Function() action) async {
    isSaving = true;
    _notify();
    final result = await action();
    if (result is Ok) {
      if (await _employees.listMyCompanyEmployees(user) case Ok(:final value)) {
        employees = value;
      }
    }
    isSaving = false;
    _notify();
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
