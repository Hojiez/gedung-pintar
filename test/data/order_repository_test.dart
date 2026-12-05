import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/payment/payment_gateway.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/order.dart';
import 'package:gedung_pintar/models/service_item.dart';

import '../helpers.dart';

void main() {
  late MockDatabase db;
  late MockOrderRepository orders;
  late MockLoyaltyRepository loyalty;
  late AppUser employee;

  setUp(() {
    db = freshDb();
    orders = MockOrderRepository(db);
    loyalty = MockLoyaltyRepository(db);
    employee = userById(db, 'user-emp-a1'); // starts with 150 points
  });

  Future<int> balance() async =>
      unwrap(await loyalty.getMyAccount(employee)).points;

  Future<Order> pay(Order order, PaymentState state) async => unwrap(
    await orders.recordPayment(
      employee,
      orderId: order.id,
      paymentRef: 'REF-1',
      state: state,
    ),
  );

  group('buying services earns points once paid', () {
    test('1 point per Rp10.000, added only after payment', () async {
      // 2 x galon (20.000) + 1 x snack (5.000) = Rp45.000 -> 4 points
      final order = unwrap(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 2, 'svc-snack': 1},
        ),
      );
      expect(order.totalRupiah, 45000);
      expect(order.pointsEarned, 4);
      expect(order.status, OrderStatus.awaitingPayment);
      expect(await balance(), 150);

      final paid = await pay(order, PaymentState.paid);
      expect(paid.status, OrderStatus.pending);
      expect(paid.paymentRef, 'REF-1');
      expect(await balance(), 154);
    });

    test('a payment recorded twice adds the points once', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-galon': 1}),
      );
      await pay(order, PaymentState.paid);
      await pay(order, PaymentState.paid);
      expect(await balance(), 152);
    });

    test('pending keeps waiting; failed cancels without points', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-galon': 1}),
      );
      expect(
        (await pay(order, PaymentState.pending)).status,
        OrderStatus.awaitingPayment,
      );
      expect(
        (await pay(order, PaymentState.failed)).status,
        OrderStatus.cancelled,
      );
      // A cancelled order cannot be paid afterwards.
      expect(
        (await pay(order, PaymentState.paid)).status,
        OrderStatus.cancelled,
      );
      expect(await balance(), 150);
    });

    test('nobody can record a payment for someone else\'s order', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-galon': 1}),
      );
      expect(
        failureOf(
          await orders.recordPayment(
            userById(db, 'user-emp-a2'),
            orderId: order.id,
            state: PaymentState.paid,
          ),
        ),
        isA<NotFound>(),
      );
      expect(await balance(), 150);
    });

    test('records a positive loyalty transaction for the order', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-galon': 1}),
      );
      await pay(order, PaymentState.paid);
      final history = unwrap(await loyalty.listMyTransactions(employee));
      expect(history.first.amount, 2);
      expect(history.first.reason, contains(order.id));
    });

    test('order appears in the user\'s order history', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-bread': 1}),
      );
      final history = unwrap(await orders.listOrders(employee));
      expect(history.map((o) => o.id), [order.id]);
    });
  });

  group('invalid orders change nothing', () {
    Future<void> expectUnchanged() async {
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 150);
      expect(unwrap(await orders.listOrders(employee)), isEmpty);
    }

    test('rejects an empty cart', () async {
      expect(
        failureOf(await orders.placeOrder(employee, quantities: {})),
        isA<ValidationFailure>(),
      );
      await expectUnchanged();
    });

    test('rejects a zero quantity', () async {
      expect(
        failureOf(
          await orders.placeOrder(employee, quantities: {'svc-galon': 0}),
        ),
        isA<ValidationFailure>(),
      );
      await expectUnchanged();
    });

    test('rejects a service from another building', () async {
      db.services.add(
        const ServiceItem(
          id: 'svc-other',
          buildingId: 'bld-other',
          name: 'Galon Gedung Lain',
          priceRupiah: 1000,
          category: ServiceCategory.galon,
        ),
      );
      expect(
        failureOf(
          await orders.placeOrder(employee, quantities: {'svc-other': 1}),
        ),
        isA<NotFound>(),
      );
      await expectUnchanged();
    });

    test('rejects a user without a points account (building admin)', () async {
      final admin = userById(db, 'user-admin');
      expect(
        failureOf(await orders.placeOrder(admin, quantities: {'svc-galon': 1})),
        isA<NotFound>(),
      );
    });
  });
}
