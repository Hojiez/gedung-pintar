import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/payment/payment_gateway.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/data/mock/mock_service_repository.dart';
import 'package:gedung_pintar/features/employee/services/view_models/services_view_model.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/order.dart';
import 'package:gedung_pintar/models/service_item.dart';

import '../../helpers.dart';

void main() {
  late MockDatabase db;
  late ServicesViewModel vm;
  late SimulatedPaymentGateway payments;

  ServiceItem item(String id) => db.services.firstWhere((s) => s.id == id);

  setUp(() async {
    db = freshDb();
    payments = SimulatedPaymentGateway();
    vm = ServicesViewModel(
      user: userById(db, 'user-emp-a1'),
      services: MockServiceRepository(db),
      orders: MockOrderRepository(db),
      payments: payments,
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
    expect(vm.pointsToEarn, 4);
    vm.decrement(item('svc-galon'));
    expect(vm.cartTotal, 25000);
  });

  Future<int> balance() async =>
      unwrap(await MockLoyaltyRepository(db).getMyAccount(vm.user)).points;

  group('paying', () {
    test('paid: cart cleared, order in history, points added', () async {
      vm.increment(item('svc-galon'));
      final order = unwrap(await vm.placeOrder());
      expect(order.status, OrderStatus.pending);
      expect(vm.isCartEmpty, isTrue);
      expect(vm.orders.single.pointsEarned, 2);
      expect(await balance(), 152);
    });

    test('bank transfer: waits for payment, no points until checked', () async {
      payments.result = PaymentState.pending;
      vm.increment(item('svc-galon'));
      final order = unwrap(await vm.placeOrder());
      expect(order.status, OrderStatus.awaitingPayment);
      expect(order.paymentRef, isNotNull);
      expect(vm.isCartEmpty, isTrue);
      expect(await balance(), 150);

      // Still not paid.
      unwrap(await vm.checkPayment(vm.orders.single));
      expect(vm.orders.single.status, OrderStatus.awaitingPayment);
      expect(await balance(), 150);

      // Paid now; checking twice gives the points once.
      payments.result = PaymentState.paid;
      unwrap(await vm.checkPayment(vm.orders.single));
      unwrap(await vm.checkPayment(vm.orders.single));
      expect(vm.orders.single.status, OrderStatus.pending);
      expect(await balance(), 152);
    });

    test('popup closed without paying: cancelled, cart kept', () async {
      payments.result = PaymentState.unpaid;
      vm.increment(item('svc-galon'));
      final order = unwrap(await vm.placeOrder());
      expect(order.status, OrderStatus.cancelled);
      expect(vm.cartCount, 1);
      expect(await balance(), 150);
    });

    test('payment service down: error, order cancelled, cart kept', () async {
      vm = ServicesViewModel(
        user: vm.user,
        services: MockServiceRepository(db),
        orders: MockOrderRepository(db),
        payments: _BrokenGateway(),
      );
      await vm.load();
      vm.increment(item('svc-galon'));
      expect(failureOf(await vm.placeOrder()), isA<PaymentFailure>());
      expect(vm.cartCount, 1);
      expect(vm.orders.single.status, OrderStatus.cancelled);
      expect(await balance(), 150);
    });
  });
}

class _BrokenGateway implements PaymentGateway {
  @override
  Future<Result<PaymentAttempt>> pay({
    required Order order,
    required AppUser payer,
  }) async => const Result.err(PaymentFailure());

  @override
  Future<Result<PaymentState>> checkStatus(String paymentRef) async =>
      const Result.err(PaymentFailure());
}
