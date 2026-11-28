import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_auth_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_employee_repository.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/core/loyalty/loyalty_rules.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/employee_draft.dart';

import '../helpers.dart';

EmployeeDraft draft(String name, String email, String number) =>
    EmployeeDraft(name: name, email: email, employeeNumber: number);

void main() {
  late MockDatabase db;
  late MockEmployeeRepository repo;
  late AppUser hrA;
  late AppUser hrB;
  var passwordCounter = 0;

  setUp(() {
    db = freshDb();
    passwordCounter = 0;
    repo = MockEmployeeRepository(
      db,
      passwordGenerator: () => 'pass${++passwordCounter}',
    );
    hrA = userById(db, 'user-hr-a'); // PT Contoh Satu
    hrB = userById(db, 'user-hr-b'); // PT Contoh Dua
  });

  group('HR list isolation by company', () {
    test('HR only receives employees of their own company', () async {
      final list = unwrap(await repo.listMyCompanyEmployees(hrA));
      expect(list.every((u) => u.companyId == hrA.companyId), isTrue);
      expect(
        list.map((u) => u.id),
        unorderedEquals(['user-emp-a1', 'user-emp-a2']),
      );
    });

    test(
      'HR of another company gets a different, non-overlapping list',
      () async {
        final idsA = unwrap(await repo.listMyCompanyEmployees(hrA))
            .map((u) => u.id)
            .toSet();
        final listB = unwrap(await repo.listMyCompanyEmployees(hrB));
        expect(listB.map((u) => u.id), ['user-emp-b1']);
        expect(listB.any((u) => idsA.contains(u.id)), isFalse);
      },
    );

    test(
      'employees added or imported by HR A are never visible to HR B',
      () async {
        unwrap(
          await repo.addEmployee(hrA, draft('Baru', 'baru@x.test', 'EMP-10')),
        );
        unwrap(
          await repo.importEmployees(hrA, [
            draft('Impor 1', 'i1@x.test', 'EMP-11'),
            draft('Impor 2', 'i2@x.test', 'EMP-12'),
          ]),
        );
        final listA = unwrap(await repo.listMyCompanyEmployees(hrA));
        final listB = unwrap(await repo.listMyCompanyEmployees(hrB));
        expect(listA, hasLength(5));
        expect(listB.map((u) => u.id), ['user-emp-b1']);
      },
    );

    test('employees and the building admin cannot list employees', () async {
      expect(
        failureOf(
          await repo.listMyCompanyEmployees(userById(db, 'user-emp-a1')),
        ),
        isA<PermissionDenied>(),
      );
      expect(
        failureOf(
          await repo.listMyCompanyEmployees(userById(db, 'user-admin')),
        ),
        isA<PermissionDenied>(),
      );
    });
  });

  group('points account for new employees', () {
    test('added and imported employees get a welcome-bonus account', () async {
      final loyalty = MockLoyaltyRepository(db);
      final added = unwrap(
        await repo.addEmployee(hrA, draft('Baru', 'baru@x.test', 'EMP-10')),
      );
      final imported = unwrap(
        await repo.importEmployees(hrA, [
          draft('Impor', 'impor@x.test', 'EMP-11'),
        ]),
      );
      for (final user in [added.user, imported.single.user]) {
        final account = unwrap(await loyalty.getMyAccount(user));
        expect(account.points, LoyaltyRules.welcomeBonus);
        final history = unwrap(await loyalty.listMyTransactions(user));
        expect(history.single.amount, LoyaltyRules.welcomeBonus);
      }
    });
  });

  group('addEmployee', () {
    test(
      'creates an account in HR\'s company with a temporary password',
      () async {
        final account = unwrap(
          await repo.addEmployee(
            hrA,
            draft('  Budi Demo ', ' Budi@X.test ', 'EMP-10'),
          ),
        );
        expect(account.user.companyId, hrA.companyId);
        expect(account.user.role, UserRole.employee);
        expect(account.user.name, 'Budi Demo');
        expect(account.user.email, 'budi@x.test'); // trimmed, lower case
        expect(account.temporaryPassword, 'pass1');
      },
    );

    test(
      'the new employee can log in with email and temporary password',
      () async {
        unwrap(
          await repo.addEmployee(hrA, draft('Budi', 'budi@x.test', 'EMP-10')),
        );
        final auth = MockAuthRepository(db);
        final user = unwrap(
          await auth.signInWithEmail(email: 'BUDI@x.test', password: 'pass1'),
        );
        expect(user.name, 'Budi');
        expect(
          failureOf(
            await auth.signInWithEmail(email: 'budi@x.test', password: 'wrong'),
          ),
          isA<ValidationFailure>(),
        );
      },
    );

    test('rejects bad input', () async {
      Future<String> error(EmployeeDraft d) async =>
          failureOf(await repo.addEmployee(hrA, d)).message;
      expect(await error(draft(' ', 'a@x.test', 'E1')), 'Nama wajib diisi.');
      expect(
        await error(draft('A', 'bukan-email', 'E1')),
        'Format email tidak valid.',
      );
      expect(
        await error(draft('A', 'a1@contoh-satu.test', 'E1')),
        contains('sudah dipakai'),
      );
      expect(
        await error(draft('A', 'a@x.test', '')),
        'Nomor karyawan wajib diisi.',
      );
      expect(
        await error(draft('A', 'a@x.test', 'EMP-001')),
        contains('sudah dipakai'),
      );
    });

    test('the same employee number is allowed in another company', () async {
      final account = unwrap(
        await repo.addEmployee(hrB, draft('B2', 'b2@x.test', 'EMP-002')),
      );
      expect(account.user.companyId, 'cmp-b');
    });

    test('an employee cannot add employees', () async {
      expect(
        failureOf(
          await repo.addEmployee(
            userById(db, 'user-emp-a1'),
            draft('X', 'x@x.test', 'E'),
          ),
        ),
        isA<PermissionDenied>(),
      );
    });
  });

  group('importEmployees', () {
    test('valid file: everyone is created with their own password', () async {
      final accounts = unwrap(
        await repo.importEmployees(hrA, [
          draft('Satu', 's1@x.test', 'EMP-21'),
          draft('Dua', 's2@x.test', 'EMP-22'),
        ]),
      );
      expect(accounts.map((a) => a.temporaryPassword), ['pass1', 'pass2']);
      expect(accounts.every((a) => a.user.companyId == 'cmp-a'), isTrue);
    });

    test('one bad row: nothing is saved, errors name the file lines', () async {
      final result = await repo.importEmployees(hrA, [
        draft('Satu', 's1@x.test', 'EMP-21'),
        draft('', 's2@x.test', 'EMP-22'), // line 3: no name
        draft('Tiga', 's1@x.test', 'EMP-23'), // line 4: duplicate email in file
      ]);
      final failure = failureOf(result) as ImportFailure;
      expect(failure.errors.map((e) => e.row), [3, 4]);
      expect(unwrap(await repo.listMyCompanyEmployees(hrA)), hasLength(2));
    });

    test('an empty file is rejected', () async {
      expect(
        failureOf(await repo.importEmployees(hrA, [])),
        isA<ValidationFailure>(),
      );
    });
  });
}
