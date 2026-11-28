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
  static const maxEmployeeNumberLength = 20;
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
    final error = _validate(
      draft,
      requester,
      takenEmails: {},
      takenNumbers: {},
    );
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
    final numbersInFile = <String>{};
    for (final (index, draft) in drafts.indexed) {
      final error = _validate(
        draft,
        requester,
        takenEmails: emailsInFile,
        takenNumbers: numbersInFile,
      );
      // Line 1 is the header, so data starts at line 2.
      if (error != null) errors.add(RowError(row: index + 2, message: error));
      emailsInFile.add(_normalizeEmail(draft.email));
      numbersInFile.add(draft.employeeNumber.trim());
    }
    if (errors.isNotEmpty) return Result.err(ImportFailure(errors));

    // All rows are valid: save them all.
    return Result.ok([for (final draft in drafts) _create(requester, draft)]);
  }

  bool _isHr(AppUser user) =>
      user.role == UserRole.hr && user.companyId != null;

  /// Returns an Indonesian error message, or null when the draft is valid.
  String? _validate(
    EmployeeDraft draft,
    AppUser requester, {
    required Set<String> takenEmails,
    required Set<String> takenNumbers,
  }) {
    final name = draft.name.trim();
    final email = _normalizeEmail(draft.email);
    final number = draft.employeeNumber.trim();

    if (name.isEmpty) return 'Nama wajib diisi.';
    if (name.length > maxNameLength) {
      return 'Nama maksimal $maxNameLength karakter.';
    }
    if (!_emailPattern.hasMatch(email)) return 'Format email tidak valid.';
    if (takenEmails.contains(email) || _db.users.any((u) => u.email == email)) {
      return 'Email $email sudah dipakai.';
    }
    if (number.isEmpty) return 'Nomor karyawan wajib diisi.';
    if (number.length > maxEmployeeNumberLength) {
      return 'Nomor karyawan maksimal $maxEmployeeNumberLength karakter.';
    }
    final numberTaken =
        takenNumbers.contains(number) ||
        _db.users.any(
          (u) =>
              u.companyId == requester.companyId && u.employeeNumber == number,
        );
    if (numberTaken) return 'Nomor karyawan $number sudah dipakai.';
    return null;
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
      employeeNumber: draft.employeeNumber.trim(),
    );
    final password = _generatePassword();
    _db
      ..users.add(user)
      ..passwords[user.email] = password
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
