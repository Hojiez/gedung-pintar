import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/data/mock/mock_attendance_repository.dart';
import 'package:gedung_pintar/data/mock/mock_company_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/features/employee/home/view_models/home_view_model.dart';
import 'package:gedung_pintar/models/app_user.dart';

import '../../helpers.dart';

void main() {
  late MockDatabase db;
  late AppUser employee;
  late HomeViewModel vm;

  setUp(() async {
    db = freshDb();
    employee = userById(db, 'user-emp-a1');
    vm = HomeViewModel(
      user: employee,
      loyalty: MockLoyaltyRepository(db),
      attendance: MockAttendanceRepository(db),
      companies: MockCompanyRepository(db),
      clock: db.now,
    );
    await vm.load();
  });

  tearDown(() => vm.dispose());

  test('loads balance, company and recent points', () {
    expect(vm.points, 150);
    expect(vm.company?.name, 'PT Contoh Satu');
    expect(vm.recentTransactions.single.reason, 'Bonus selamat datang');
    expect(vm.hasCheckedInToday, isFalse);
  });

  test('check-in records the time and can only happen once a day', () async {
    await vm.checkIn();
    expect(vm.hasCheckedInToday, isTrue);
    expect(vm.todayCheckIn!.checkInAt, db.now());

    // The repository also refuses a second check-in on the same day.
    final again = await MockAttendanceRepository(db).checkIn(employee);
    expect(failureOf(again).message, contains('sudah absen'));
  });

  test('balance refreshes when an order is placed elsewhere', () async {
    await MockOrderRepository(db)
        .placeOrder(employee, quantities: {'svc-galon': 1});
    await pumpEventQueue(); // let the change stream deliver

    expect(vm.points, 130);
    expect(vm.recentTransactions.first.amount, -20);
  });

  test('recent points shows at most 5 entries', () async {
    final orders = MockOrderRepository(db);
    for (var i = 0; i < 7; i++) {
      await orders.placeOrder(employee, quantities: {'svc-snack': 1});
    }
    await pumpEventQueue();
    expect(vm.recentTransactions, hasLength(HomeViewModel.recentLimit));
  });
}
