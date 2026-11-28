import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/company.dart';

abstract interface class CompanyRepository {
  /// All companies in the requester's building. Building admin only.
  Future<Result<List<Company>>> listCompaniesInMyBuilding(AppUser requester);

  /// The requester's own company. Fails for the building admin.
  Future<Result<Company>> getMyCompany(AppUser requester);
}
