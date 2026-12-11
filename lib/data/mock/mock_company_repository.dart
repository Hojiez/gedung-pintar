import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../core/loyalty/loyalty_rules.dart';
import '../../models/company.dart';
import '../../models/employee_draft.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../repositories/company_repository.dart';
import 'mock_database.dart';
import 'mock_employee_repository.dart';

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

  @override
  Future<Result<NewCompany>> createCompany(
    AppUser requester, {
    required String name,
    required List<int> floors,
    required String hrName,
    required String hrEmail,
  }) async {
    await _db.simulateLatency();
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    final building = _db.buildings
        .where((b) => b.id == requester.buildingId)
        .firstOrNull;
    if (building == null) return const Result.err(NotFound());

    // Same checks as the database function.
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > 80) {
      return const Result.err(
        ValidationFailure('Nama perusahaan wajib diisi (maksimal 80 karakter).'),
      );
    }
    if (_db.companies.any(
      (c) =>
          c.buildingId == building.id &&
          c.name.toLowerCase() == cleanName.toLowerCase(),
    )) {
      return Result.err(
        ValidationFailure('Perusahaan "$cleanName" sudah ada di gedung ini.'),
      );
    }
    final sorted = ({...floors}.toList())..sort();
    if (sorted.isEmpty) {
      return const Result.err(ValidationFailure('Pilih minimal satu lantai.'));
    }
    if (sorted.first < 1 || sorted.last > building.totalFloors) {
      return Result.err(
        ValidationFailure('Lantai harus antara 1 dan ${building.totalFloors}.'),
      );
    }
    final cleanHr = hrName.trim();
    if (cleanHr.isEmpty || cleanHr.length > 60) {
      return const Result.err(
        ValidationFailure('Nama HR wajib diisi (maksimal 60 karakter).'),
      );
    }
    final email = hrEmail.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return const Result.err(
        ValidationFailure('Format email HR tidak valid.'),
      );
    }
    if (_db.users.any((u) => u.email.toLowerCase() == email)) {
      return Result.err(ValidationFailure('Email $email sudah dipakai.'));
    }

    final company = Company(
      id: _db.nextId('cmp'),
      buildingId: building.id,
      name: cleanName,
      floors: sorted,
    );
    final hr = AppUser(
      id: _db.nextId('user'),
      buildingId: building.id,
      companyId: company.id,
      role: UserRole.hr,
      name: cleanHr,
      email: email,
      employeeNumber: 'HR-001',
      mustChangePassword: true,
    );
    final password = MockEmployeeRepository.randomPassword();
    _db
      ..companies.add(company)
      ..users.add(hr)
      ..passwords[email] = password
      ..initialPasswords[hr.id] = password
      ..loyaltyAccounts[hr.id] = LoyaltyAccount(
        userId: hr.id,
        points: LoyaltyRules.welcomeBonus,
      )
      ..loyaltyTransactions.add(
        LoyaltyTransaction(
          userId: hr.id,
          amount: LoyaltyRules.welcomeBonus,
          reason: 'Bonus selamat datang',
          createdAt: _db.now(),
        ),
      )
      ..markChanged('loyalty');
    return Result.ok(
      NewCompany(
        company: company,
        hr: NewEmployeeAccount(user: hr, temporaryPassword: password),
      ),
    );
  }
}
