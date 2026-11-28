import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/company.dart';
import '../repositories/company_repository.dart';
import 'mock_database.dart';

class MockCompanyRepository implements CompanyRepository {
  MockCompanyRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<List<Company>>> listCompaniesInMyBuilding(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final companies = _db.companies
        .where((c) => c.buildingId == requester.buildingId)
        .toList();
    return Result.ok(List.unmodifiable(companies));
  }

  @override
  Future<Result<Company>> getMyCompany(AppUser requester) async {
    await _db.simulateLatency();
    final company = _db.companies
        .where(
          (c) =>
              c.id == requester.companyId &&
              c.buildingId == requester.buildingId,
        )
        .firstOrNull;
    return company == null ? const Result.err(NotFound()) : Result.ok(company);
  }
}
