import 'dart:math';

import '../../core/loyalty/loyalty_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/employee_draft.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../repositories/employee_repository.dart';
import 'mock_database.dart';

class MockEmployeeRepository implements EmployeeRepository {
  MockEmployeeRepository(this._db, {String Function()? passwordGenerator})
    : _generatePassword = passwordGenerator ?? _randomPassword;

  final MockDatabase _db;
  final String Function() _generatePassword;

  static const maxNameLength = 60;
  static const employeeNumberPrefix = 'EMP-';
  static const maxImportRows = 500;
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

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
  Future<Result<NewEmployeeAccount>> addEmployee(
    AppUser requester,
    EmployeeDraft draft,
  ) async {
    await _db.simulateLatency();
    if (!_isHr(requester)) return const Result.err(PermissionDenied());
    final error = _validate(requester, draft, takenEmails: {});
    if (error != null) return Result.err(ValidationFailure(error));
    return Result.ok(_create(requester, draft));
  }

  @override
  Future<Result<List<NewEmployeeAccount>>> importEmployees(
    AppUser requester,
    List<EmployeeDraft> drafts,
  ) async {
    await _db.simulateLatency();
    if (!_isHr(requester)) return const Result.err(PermissionDenied());
    if (drafts.isEmpty) {
      return const Result.err(
        ValidationFailure('File tidak berisi data karyawan.'),
      );
    }
    if (drafts.length > maxImportRows) {
      return const Result.err(
        ValidationFailure('Maksimal $maxImportRows karyawan per file.'),
      );
    }

    // Check every row first (also against earlier rows in the same file).
    final errors = <RowError>[];
    final emailsInFile = <String>{};
    for (final (index, draft) in drafts.indexed) {
      final error = _validate(requester, draft, takenEmails: emailsInFile);
      // Line 1 is the header, so data starts at line 2.
      if (error != null) errors.add(RowError(row: index + 2, message: error));
      emailsInFile.add(_normalizeEmail(draft.email));
    }
    if (errors.isNotEmpty) return Result.err(ImportFailure(errors));

    // All rows are valid: save them all.
    return Result.ok([for (final draft in drafts) _create(requester, draft)]);
  }

  @override
  Future<Result<String?>> getInitialPassword(
    AppUser requester,
    String employeeId,
  ) async {
    await _db.simulateLatency();
    if (!_isHr(requester)) return const Result.err(PermissionDenied());
    final target = _db.users.where((u) => u.id == employeeId).firstOrNull;
    if (target == null ||
        target.role != UserRole.employee ||
        target.companyId != requester.companyId) {
      return const Result.err(NotFound('Karyawan tidak ditemukan.'));
    }
    if (!target.mustChangePassword) return const Result.ok(null);
    return Result.ok(_db.initialPasswords[employeeId]);
  }

  @override
  Future<Result<void>> requestPasswordReset(
    AppUser requester,
    String employeeId,
  ) async {
    await _db.simulateLatency();
    if (!_isHr(requester)) return const Result.err(PermissionDenied());
    final index = _db.users.indexWhere((u) => u.id == employeeId);
    if (index == -1) {
      return const Result.err(NotFound('Karyawan tidak ditemukan.'));
    }
    final target = _db.users[index];
    if (target.role != UserRole.employee ||
        target.companyId != requester.companyId) {
      return const Result.err(NotFound('Karyawan tidak ditemukan.'));
    }
    _db.users[index] = target.copyWith(passwordResetRequestedAt: _db.now());
    return const Result.ok(null);
  }

  bool _isHr(AppUser user) =>
      user.role == UserRole.hr && user.companyId != null;

  /// Returns an Indonesian error message, or null when the draft is valid.
  String? _validate(
    AppUser requester,
    EmployeeDraft draft, {
    required Set<String> takenEmails,
  }) {
    final name = draft.name.trim();
    final email = _normalizeEmail(draft.email);

    if (name.isEmpty) return 'Nama wajib diisi.';
    if (name.length > maxNameLength) {
      return 'Nama maksimal $maxNameLength karakter.';
    }
    if (!_emailPattern.hasMatch(email)) return 'Format email tidak valid.';
    final floor = draft.floor;
    if (floor != null) {
      final company = _db.companies
          .where((c) => c.id == requester.companyId)
          .firstOrNull;
      if (company != null && !company.floors.contains(floor)) {
        return 'Lantai $floor bukan lantai perusahaan Anda.';
      }
    }
    if (takenEmails.contains(email) || _db.users.any((u) => u.email == email)) {
      return 'Email $email sudah dipakai.';
    }
    return null;
  }

  /// The next free number in the requester's company: the highest
  /// existing `EMP-<n>` plus one, as EMP-001, EMP-002, ...
  /// With Supabase this should come from a per-company counter in the
  /// database, so two HR users adding at once never get the same number.
  String _nextEmployeeNumber(String? companyId) {
    final pattern = RegExp('^${RegExp.escape(employeeNumberPrefix)}(\\d+)\$');
    var highest = 0;
    for (final u in _db.users.where((u) => u.companyId == companyId)) {
      final match = pattern.firstMatch(u.employeeNumber ?? '');
      if (match != null) highest = max(highest, int.parse(match.group(1)!));
    }
    return '$employeeNumberPrefix${(highest + 1).toString().padLeft(3, '0')}';
  }

  /// Company and building always come from the HR user, never the input.
  NewEmployeeAccount _create(AppUser requester, EmployeeDraft draft) {
    final user = AppUser(
      id: _db.nextId('user'),
      buildingId: requester.buildingId,
      companyId: requester.companyId,
      role: UserRole.employee,
      name: draft.name.trim(),
      email: _normalizeEmail(draft.email),
      employeeNumber: _nextEmployeeNumber(requester.companyId),
      floor: draft.floor,
      mustChangePassword: true,
    );
    final password = _generatePassword();
    _db
      ..users.add(user)
      ..passwords[user.email] = password
      ..initialPasswords[user.id] = password
      // Every new employee gets a points account with the welcome bonus,
      // same as the seeded users. With Supabase this belongs in the same
      // database function that creates the user.
      ..loyaltyAccounts[user.id] = LoyaltyAccount(
        userId: user.id,
        points: LoyaltyRules.welcomeBonus,
      )
      ..loyaltyTransactions.add(
        LoyaltyTransaction(
          userId: user.id,
          amount: LoyaltyRules.welcomeBonus,
          reason: 'Bonus selamat datang',
          createdAt: _db.now(),
        ),
      )
      ..markChanged('loyalty');
    return NewEmployeeAccount(user: user, temporaryPassword: password);
  }

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  /// 10 characters without look-alikes (0/O, 1/l/I).
  static String _randomPassword() {
    const alphabet = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(
      10,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }
}
