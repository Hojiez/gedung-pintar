import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/data/mock/mock_payment_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/features/employee/services/view_models/services_view_model.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/order.dart';

import '../../helpers.dart';

/// The mobile app pays services online (Midtrans). Points are added only
/// once the payment is confirmed.
void main() {
  late MockDatabase db;
  late MockPaymentRepository payments;
  late ServicesViewModel vm;
  late AppUser employee;

  Future<int> points() async =>
      unwrap(await MockLoyaltyRepository(db).getMyAccount(employee)).points;

  /// 2 galon = Rp40.000 = 4 points. Returns the started order's id.
  Future<String> checkout() async {
    final galon = db.services.firstWhere((s) => s.id == 'svc-galon');
    vm
      ..increment(galon)
      ..increment(galon);
    return unwrap(await vm.startPayment()).orderId;
  }

  setUp(() async {
    db = freshDb();
    employee = userById(db, 'user-emp-a1'); // starts with 150 points
    final orders = MockOrderRepository(db);
    payments = MockPaymentRepository(orders);
    vm = ServicesViewModel(
      user: employee,
      services: MockServiceRepository(db),
      orders: orders,
      payments: payments,
    );
    await vm.load();
  });

  tearDown(() => vm.dispose());

  test('starting a payment creates an unpaid order without points', () async {
    await checkout();
    expect(vm.paysOnline, isTrue);
    expect(db.orders.single.status, OrderStatus.awaitingPayment);
    expect(db.orders.single.paymentUrl, isNotNull);
    expect(await points(), 150);
  });

  test('a paid order adds its points and empties the cart', () async {
    final id = await checkout();
    final result = await vm.finishPayment(id, fromCart: true);

    expect(unwrap(result), OrderStatus.pending);
    expect(await points(), 154);
    expect(vm.isCartEmpty, isTrue);
    expect(vm.orders.single.status, OrderStatus.pending);
  });

  test('checking a paid order again does not add points twice', () async {
    final id = await checkout();
    await vm.finishPayment(id, fromCart: true);
    await vm.finishPayment(id);
    expect(await points(), 154);
  });

  test('closing the payment page before paying cancels the order and '
      'keeps the cart', () async {
    payments.nextResult = null; // no payment method chosen
    final id = await checkout();
    final result = await vm.finishPayment(id, fromCart: true);

    expect(unwrap(result), OrderStatus.cancelled);
    expect(await points(), 150);
    expect(vm.cartCount, 2);
  });

  test('a waiting payment (bank transfer) can be finished later from the '
      'history', () async {
    payments.nextResult = OrderStatus.awaitingPayment;
    final id = await checkout();
    expect(
      unwrap(await vm.finishPayment(id, fromCart: true)),
      OrderStatus.awaitingPayment,
    );
    expect(vm.isCartEmpty, isTrue);
    expect(await points(), 150);

    payments.nextResult = OrderStatus.pending; // the transfer arrived
    expect(unwrap(await vm.finishPayment(id)), OrderStatus.pending);
    expect(await points(), 154);
  });

  test('without online payment (the website) nothing changes', () async {
    final web = ServicesViewModel(
      user: employee,
      services: MockServiceRepository(db),
      orders: MockOrderRepository(db),
    );
    expect(web.paysOnline, isFalse);
    web.dispose();
  });

  test('an empty cart cannot be paid', () async {
    expect(failureOf(await vm.startPayment()), isA<ValidationFailure>());
    expect(db.orders, isEmpty);
  });
}
