import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/features/employee/services/view_models/services_view_model.dart';
import 'package:gedung_pintar/models/service_item.dart';

import '../../helpers.dart';

void main() {
  late MockDatabase db;
  late ServicesViewModel vm;

  ServiceItem item(String id) => db.services.firstWhere((s) => s.id == id);

  setUp(() async {
    db = freshDb();
    vm = ServicesViewModel(
      user: userById(db, 'user-emp-a1'), // 150 points
      services: MockServiceRepository(db),
      orders: MockOrderRepository(db),
      loyalty: MockLoyaltyRepository(db),
    );
    await vm.load();
  });

  tearDown(() => vm.dispose());

  test('loads services, balance and an empty order history', () {
    expect(vm.visibleServices, hasLength(5));
    expect(vm.balance, 150);
    expect(vm.orders, isEmpty);
  });

  test('category filter shows only that category', () {
    vm.selectCategory(ServiceCategory.vending);
    expect(vm.visibleServices.map((s) => s.category).toSet(), {
      ServiceCategory.vending,
    });
    vm.selectCategory(null);
    expect(vm.visibleServices, hasLength(5));
  });

  test('cart adds, removes and totals items', () {
    vm
      ..increment(item('svc-galon'))
      ..increment(item('svc-galon'))
      ..increment(item('svc-snack'));
    expect(vm.cartCount, 3);
    expect(vm.cartTotal, 45);
    expect(vm.balanceAfter, 105);

    vm.decrement(item('svc-galon'));
    expect(vm.quantityOf(item('svc-galon')), 1);
    vm.decrement(item('svc-galon'));
    expect(vm.quantityOf(item('svc-galon')), 0);
    expect(vm.cartTotal, 5);
  });

  test('cannot place an order that costs more than the balance', () {
    for (var i = 0; i < 6; i++) {
      vm.increment(item('svc-laundry')); // 6 x 30 = 180
    }
    expect(vm.canAfford, isFalse);
    expect(vm.canPlaceOrder, isFalse);
  });

  test(
    'placing an order deducts points, clears the cart, adds history',
    () async {
      vm
        ..increment(item('svc-galon'))
        ..increment(item('svc-snack')); // 25

      final result = await vm.placeOrder();

      expect(result, isA<Ok<Object>>());
      expect(vm.balance, 125);
      expect(vm.isCartEmpty, isTrue);
      expect(vm.orders, hasLength(1));
      expect(vm.orders.single.totalPoints, 25);
    },
  );

  test('a rejected order keeps the cart and the balance', () async {
    // Balance drops elsewhere after the screen loaded (stale screen).
    db.loyaltyAccounts['user-emp-a1'] = db.loyaltyAccounts['user-emp-a1']!
        .copyWith(points: 10);
    vm.increment(item('svc-galon')); // 20 > 10, but the screen thinks 150

    final result = await vm.placeOrder();

    expect(failureOf(result), isA<InsufficientPoints>());
    expect(vm.cartCount, 1);
    expect(vm.balance, 10); // refreshed from the repository
    expect(vm.orders, isEmpty);
  });
}
