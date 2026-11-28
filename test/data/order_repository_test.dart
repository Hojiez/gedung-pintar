import 'package:flutter_test/flutter_test.dart';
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

  group('placeOrder: points deduction', () {
    test('deducts the order total from the balance', () async {
      // 2 x galon (20) + 1 x snack (5) = 45
      final order = unwrap(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 2, 'svc-snack': 1},
        ),
      );

      expect(order.totalPoints, 45);
      expect(order.status, OrderStatus.pending);
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 105);
    });

    test('records a negative loyalty transaction for the order', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-galon': 1}),
      );

      final history = unwrap(await loyalty.listMyTransactions(employee));
      expect(history.first.amount, -20);
      expect(history.first.reason, contains(order.id));
    });

    test('spending the exact balance leaves 0 points', () async {
      // 5 x laundry (30) = 150
      unwrap(await orders.placeOrder(employee, quantities: {'svc-laundry': 5}));
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 0);
    });

    test('order appears in the user\'s order history', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-bread': 1}),
      );
      final history = unwrap(await orders.listOrders(employee));
      expect(history.map((o) => o.id), [order.id]);
    });
  });

  group('placeOrder: rejection', () {
    test('rejects when the balance is too low and changes nothing', () async {
      // 6 x laundry (30) = 180 > 150
      final result = await orders.placeOrder(
        employee,
        quantities: {'svc-laundry': 6},
      );

      final failure = failureOf(result);
      expect(failure, isA<InsufficientPoints>());
      failure as InsufficientPoints;
      expect(failure.required, 180);
      expect(failure.available, 150);

      // Nothing was saved.
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 150);
      expect(unwrap(await loyalty.listMyTransactions(employee)), hasLength(1));
      expect(unwrap(await orders.listOrders(employee)), isEmpty);
    });

    test('rejects a second order once the balance runs out', () async {
      unwrap(await orders.placeOrder(employee, quantities: {'svc-laundry': 4}));
      // 30 points left, galon x2 = 40
      final result = await orders.placeOrder(
        employee,
        quantities: {'svc-galon': 2},
      );
      expect(failureOf(result), isA<InsufficientPoints>());
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 30);
    });

    test('rejects an empty cart', () async {
      final result = await orders.placeOrder(employee, quantities: {});
      expect(failureOf(result), isA<ValidationFailure>());
    });

    test('rejects a zero or negative quantity', () async {
      final result = await orders.placeOrder(
        employee,
        quantities: {'svc-galon': 0},
      );
      expect(failureOf(result), isA<ValidationFailure>());
    });

    test('rejects an unknown service', () async {
      final result = await orders.placeOrder(
        employee,
        quantities: {'svc-nope': 1},
      );
      expect(failureOf(result), isA<NotFound>());
    });

    test('rejects a service from another building', () async {
      db.services.add(
        const ServiceItem(
          id: 'svc-other',
          buildingId: 'bld-other',
          name: 'Galon Gedung Lain',
          pricePoints: 1,
          category: ServiceCategory.galon,
        ),
      );
      final result = await orders.placeOrder(
        employee,
        quantities: {'svc-other': 1},
      );
      expect(failureOf(result), isA<NotFound>());
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 150);
    });

    test('rejects a user without a points account (building admin)', () async {
      final admin = userById(db, 'user-admin');
      final result = await orders.placeOrder(
        admin,
        quantities: {'svc-galon': 1},
      );
      expect(failureOf(result), isA<NotFound>());
    });
  });
}
