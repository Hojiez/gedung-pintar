import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/company_repository.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/company.dart';

/// HR's employee list and the "add employee" action.
/// Every call passes [user], so the repository only returns and creates
/// employees in HR's own company.
class EmployeeListViewModel extends ChangeNotifier {
  EmployeeListViewModel({
    required this.user,
    required this._employees,
    required this._companies,
  });

  final AppUser user;
  final EmployeeRepository _employees;
  final CompanyRepository _companies;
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

  /// Saves a new employee and refreshes the list.
  Future<Result<AppUser>> addEmployee(String name) async {
    isSaving = true;
    _notify();
    final result = await _employees.addEmployee(user, name: name);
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
