import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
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
      user: userById(db, 'user-emp-a1'),
      services: MockServiceRepository(db),
      orders: MockOrderRepository(db),
    );
    await vm.load();
  });

  tearDown(() => vm.dispose());

  test('loads services and an empty order history', () {
    expect(vm.visibleServices, hasLength(5));
    expect(vm.orders, isEmpty);
  });

  test('category filter shows only that category', () {
    vm.selectCategory(ServiceCategory.vending);
    expect(vm.visibleServices.map((s) => s.category).toSet(), {
      ServiceCategory.vending,
    });
  });

  test('cart totals Rupiah and the points it will earn', () {
    vm
      ..increment(item('svc-galon'))
      ..increment(item('svc-galon'))
      ..increment(item('svc-snack'));
    expect(vm.cartCount, 3);
    expect(vm.cartTotal, 45000);
    expect(vm.pointsToEarn, 45);
    vm.decrement(item('svc-galon'));
    expect(vm.cartTotal, 25000);
  });

  test('paying clears the cart and adds the order to history', () async {
    vm.increment(item('svc-galon'));
    final result = await vm.placeOrder();
    expect(result, isA<Ok<Object>>());
    expect(vm.isCartEmpty, isTrue);
    expect(vm.orders.single.pointsEarned, 20);
  });
}
