import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/company.dart';
import '../../models/employee_draft.dart';

/// A company just added by the building admin, with its first HR login.
class NewCompany {
  const NewCompany({required this.company, required this.hr});

  final Company company;

  /// The HR account and its temporary password (shown once).
  final NewEmployeeAccount hr;
}

abstract interface class CompanyRepository {
  /// All companies in the requester's building. Building admin only.
  Future<Result<List<Company>>> listCompaniesInMyBuilding(AppUser requester);

  /// The requester's own company. Fails for the building admin.
  Future<Result<Company>> getMyCompany(AppUser requester);

  /// Building admin: adds a company on [floors] of the active building, with
  /// an HR login (nobody else could add its employees).
  Future<Result<NewCompany>> createCompany(
    AppUser requester, {
    required String name,
    required List<int> floors,
    required String hrName,
    required String hrEmail,
  });
}
