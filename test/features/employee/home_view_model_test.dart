import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/data/mock/mock_attendance_repository.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/data/mock/mock_seed.dart';
import 'package:gedung_pintar/features/employee/home/view_models/home_view_model.dart';

import '../../helpers.dart';

void main() {
  test('loads balance, company, streak and recent points', () async {
    final db = freshDb();
    final vm = HomeViewModel(
      user: userById(db, 'user-emp-a1'),
      loyalty: MockLoyaltyRepository(db),
      attendance: MockAttendanceRepository(db),
      companies: MockCompanyRepository(db),
        location: FakeLocationService(),
      clock: db.now,
    );
    await vm.load();
    expect(vm.points, 150);
    expect(vm.company?.name, 'PT Contoh Satu');
    expect(vm.streak?.weeksInRow, 0);
    expect(vm.recentTransactions.single.reason, 'Bonus selamat datang');
    vm.dispose();
  });

  test('balance refreshes when an order earns points elsewhere', () async {
    final db = freshDb();
    final employee = userById(db, 'user-emp-a1');
    final vm = HomeViewModel(
      user: employee,
      loyalty: MockLoyaltyRepository(db),
      attendance: MockAttendanceRepository(db),
      companies: MockCompanyRepository(db),
        location: FakeLocationService(),
      clock: db.now,
    );
    await vm.load();
    await MockOrderRepository(db)
        .placeOrder(employee, quantities: {'svc-galon': 1});
    await pumpEventQueue();
    expect(vm.points, 152);
    vm.dispose();
  });

  test(
    'completing the week by checking in adds the bonus and updates streak',
    () async {
      // Friday 6 Feb 2026, with Mon–Thu already checked in.
      var now = DateTime(2026, 2, 2, 8);
      final db = seedDemoData(MockDatabase(clock: () => now));
      final employee = userById(db, 'user-emp-a1');
      final attendance = MockAttendanceRepository(db);
      for (var d = 0; d < 4; d++) {
        attendance.recordCheckIn(employee, DateTime(2026, 2, 2 + d, 8));
      }
      now = DateTime(2026, 2, 6, 8);
      final vm = HomeViewModel(
        user: employee,
        loyalty: MockLoyaltyRepository(db),
        attendance: attendance,
        companies: MockCompanyRepository(db),
        location: FakeLocationService(),
        clock: () => now,
      );
      await vm.load();
      expect(vm.streak?.daysThisWeek, 4);

      await vm.checkIn();
      await pumpEventQueue();
      expect(vm.hasCheckedInToday, isTrue);
      expect(vm.streak?.thisWeekComplete, isTrue);
      expect(vm.points, 170);
      vm.dispose();
    },
  );

  test('resetting the day\'s attendance takes it off the streak again', () async {
    var now = DateTime(2026, 2, 2, 8); // Monday
    final db = seedDemoData(MockDatabase(clock: () => now));
    final employee = userById(db, 'user-emp-a1');
    final attendance = MockAttendanceRepository(db);
    for (var d = 0; d < 4; d++) {
      attendance.recordCheckIn(employee, DateTime(2026, 2, 2 + d, 8));
    }
    now = DateTime(2026, 2, 6, 8); // Friday
    final vm = HomeViewModel(
      user: employee,
      loyalty: MockLoyaltyRepository(db),
      attendance: attendance,
      companies: MockCompanyRepository(db),
      location: FakeLocationService(),
      clock: () => now,
    );
    await vm.load();
    await vm.checkIn();
    expect(vm.streak?.daysThisWeek, 5);

    await vm.resetTodayAttendance();
    expect(vm.streak?.daysThisWeek, 4);
    vm.dispose();
  });
}
