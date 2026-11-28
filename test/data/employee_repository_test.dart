import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_employee_repository.dart';
import 'package:gedung_pintar/models/app_user.dart';

import '../helpers.dart';

void main() {
  late MockDatabase db;
  late MockEmployeeRepository repo;
  late AppUser hrA;
  late AppUser hrB;

  setUp(() {
    db = freshDb();
    repo = MockEmployeeRepository(db);
    hrA = userById(db, 'user-hr-a'); // PT Contoh Satu
    hrB = userById(db, 'user-hr-b'); // PT Contoh Dua
  });

  group('HR list isolation by company', () {
    test('HR only receives employees of their own company', () async {
      final list = unwrap(await repo.listMyCompanyEmployees(hrA));

      expect(list, isNotEmpty);
      expect(list.every((u) => u.companyId == hrA.companyId), isTrue);
      expect(
        list.map((u) => u.id),
        unorderedEquals(['user-emp-a1', 'user-emp-a2']),
      );
    });

    test(
      'HR of another company gets a different, non-overlapping list',
      () async {
        final listA = unwrap(await repo.listMyCompanyEmployees(hrA));
        final listB = unwrap(await repo.listMyCompanyEmployees(hrB));

        expect(listB.map((u) => u.id), ['user-emp-b1']);
        final idsA = listA.map((u) => u.id).toSet();
        expect(listB.any((u) => idsA.contains(u.id)), isFalse);
      },
    );

    test('an employee added by HR A is never visible to HR B', () async {
      final added = unwrap(await repo.addEmployee(hrA, name: 'Karyawan Baru'));

      final listA = unwrap(await repo.listMyCompanyEmployees(hrA));
      final listB = unwrap(await repo.listMyCompanyEmployees(hrB));
      expect(listA.map((u) => u.id), contains(added.id));
      expect(listB.map((u) => u.id), isNot(contains(added.id)));
    });

    test('isolation holds with many companies and employees', () async {
      for (final hr in [hrA, hrB]) {
        for (var i = 0; i < 20; i++) {
          unwrap(await repo.addEmployee(hr, name: 'Karyawan $i'));
        }
      }
      for (final hr in [hrA, hrB]) {
        final list = unwrap(await repo.listMyCompanyEmployees(hr));
        expect(list.every((u) => u.companyId == hr.companyId), isTrue);
      }
    });

    test('the list contains employees only, not HR or admin', () async {
      final list = unwrap(await repo.listMyCompanyEmployees(hrA));
      expect(list.every((u) => u.role == UserRole.employee), isTrue);
    });

    test('employees and the building admin cannot list employees', () async {
      final employee = userById(db, 'user-emp-a1');
      final admin = userById(db, 'user-admin');
      expect(
        failureOf(await repo.listMyCompanyEmployees(employee)),
        isA<PermissionDenied>(),
      );
      expect(
        failureOf(await repo.listMyCompanyEmployees(admin)),
        isA<PermissionDenied>(),
      );
    });
  });

  group('addEmployee', () {
    test(
      'new employee always belongs to the HR user\'s company and building',
      () async {
        final added = unwrap(
          await repo.addEmployee(hrA, name: '  Budi Demo  '),
        );

        expect(added.companyId, hrA.companyId);
        expect(added.buildingId, hrA.buildingId);
        expect(added.role, UserRole.employee);
        expect(added.name, 'Budi Demo'); // trimmed
      },
    );

    test('rejects an empty name', () async {
      expect(
        failureOf(await repo.addEmployee(hrA, name: '   ')),
        isA<ValidationFailure>(),
      );
    });

    test('rejects a name that is too long', () async {
      final longName = 'a' * (MockEmployeeRepository.maxNameLength + 1);
      expect(
        failureOf(await repo.addEmployee(hrA, name: longName)),
        isA<ValidationFailure>(),
      );
    });

    test('an employee cannot add employees', () async {
      final employee = userById(db, 'user-emp-a1');
      expect(
        failureOf(await repo.addEmployee(employee, name: 'X')),
        isA<PermissionDenied>(),
      );
    });
  });
}
