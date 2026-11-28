import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_attendance_repository.dart';
import 'package:gedung_pintar/data/mock/mock_auth_repository.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/company.dart';
import 'package:gedung_pintar/models/service_item.dart';

import '../helpers.dart';

/// A second building with its own company, admin and service,
/// used to prove that building-level data does not leak.
void addOtherBuilding(MockDatabase db) {
  db.companies.add(
    const Company(
      id: 'cmp-x',
      buildingId: 'bld-2',
      name: 'PT Gedung Lain',
      floors: [1],
    ),
  );
  db.users.add(
    const AppUser(
      id: 'user-admin-2',
      buildingId: 'bld-2',
      companyId: null,
      role: UserRole.adminGedung,
      name: 'Admin Gedung Lain',
      email: 'admin@gedung-lain.test',
    ),
  );
  db.services.add(
    const ServiceItem(
      id: 'svc-x',
      buildingId: 'bld-2',
      name: 'Layanan Gedung Lain',
      priceRupiah: 1000,
      category: ServiceCategory.market,
    ),
  );
}

void main() {
  late MockDatabase db;

  setUp(() {
    db = freshDb();
    addOtherBuilding(db);
  });

  test('admin only sees companies in their own building', () async {
    final repo = MockCompanyRepository(db);
    final list1 = unwrap(
      await repo.listCompaniesInMyBuilding(userById(db, 'user-admin')),
    );
    final list2 = unwrap(
      await repo.listCompaniesInMyBuilding(userById(db, 'user-admin-2')),
    );

    expect(
      list1.map((c) => c.id),
      unorderedEquals(['cmp-a', 'cmp-b', 'cmp-c']),
    );
    expect(list2.map((c) => c.id), ['cmp-x']);
  });

  test('only the building admin can list companies', () async {
    final repo = MockCompanyRepository(db);
    expect(
      failureOf(
        await repo.listCompaniesInMyBuilding(userById(db, 'user-hr-a')),
      ),
      isA<PermissionDenied>(),
    );
  });

  test('getMyCompany returns the user\'s own company', () async {
    final repo = MockCompanyRepository(db);
    final company = unwrap(
      await repo.getMyCompany(userById(db, 'user-emp-b1')),
    );
    expect(company.id, 'cmp-b');
  });

  test('services are filtered by building', () async {
    final repo = MockServiceRepository(db);
    final list = unwrap(
      await repo.listServicesInMyBuilding(userById(db, 'user-emp-a1')),
    );
    expect(list.every((s) => s.buildingId == 'bld-1'), isTrue);
    expect(list.map((s) => s.id), isNot(contains('svc-x')));
  });

  test('loyalty data is personal', () async {
    final repo = MockLoyaltyRepository(db);
    final a1 = userById(db, 'user-emp-a1');
    final history = unwrap(await repo.listMyTransactions(a1));
    expect(history.every((t) => t.userId == a1.id), isTrue);
  });

  test(
    'orders: employees see their own, admin sees only their building',
    () async {
      final repo = MockOrderRepository(db);
      final a1 = userById(db, 'user-emp-a1');
      final b1 = userById(db, 'user-emp-b1');
      unwrap(await repo.placeOrder(a1, quantities: {'svc-galon': 1}));
      unwrap(await repo.placeOrder(b1, quantities: {'svc-snack': 1}));

      expect(unwrap(await repo.listOrders(a1)).single.userId, a1.id);
      expect(unwrap(await repo.listOrders(b1)).single.userId, b1.id);
      expect(
        unwrap(await repo.listOrders(userById(db, 'user-admin'))),
        hasLength(2),
      );
      expect(
        unwrap(await repo.listOrders(userById(db, 'user-admin-2'))),
        isEmpty,
      );
    },
  );

  test('attendance: HR sees only their company', () async {
    final repo = MockAttendanceRepository(db);
    unwrap(await repo.checkIn(userById(db, 'user-emp-a1')));
    unwrap(await repo.checkIn(userById(db, 'user-emp-b1')));

    final listA = unwrap(
      await repo.listMyCompanyAttendance(userById(db, 'user-hr-a')),
    );
    expect(listA.single.userId, 'user-emp-a1');
    expect(listA.every((a) => a.companyId == 'cmp-a'), isTrue);
  });

  test(
    'attendance: employee sees only their own, cannot see company list',
    () async {
      final repo = MockAttendanceRepository(db);
      final a1 = userById(db, 'user-emp-a1');
      unwrap(await repo.checkIn(a1));
      unwrap(await repo.checkIn(userById(db, 'user-emp-a2')));

      expect(unwrap(await repo.listMyAttendance(a1)).single.userId, a1.id);
      expect(
        failureOf(await repo.listMyCompanyAttendance(a1)),
        isA<PermissionDenied>(),
      );
    },
  );

  test('building admin cannot check in (no company)', () async {
    final repo = MockAttendanceRepository(db);
    expect(
      failureOf(await repo.checkIn(userById(db, 'user-admin'))),
      isA<PermissionDenied>(),
    );
  });

  test('login offers exactly one admin, one HR and one employee', () async {
    final users = unwrap(await MockAuthRepository(db).listDemoUsers());
    expect(
      users.map((u) => u.role),
      unorderedEquals([UserRole.adminGedung, UserRole.hr, UserRole.employee]),
    );
  });
}
