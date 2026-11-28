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

  group('buying services earns points', () {
    test('1 point per Rp1.000 is added to the balance', () async {
      // 2 x galon (20.000) + 1 x snack (5.000) = Rp45.000 -> 45 points
      final order = unwrap(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 2, 'svc-snack': 1},
        ),
      );

      expect(order.totalRupiah, 45000);
      expect(order.pointsEarned, 45);
      expect(order.status, OrderStatus.pending);
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 195);
    });

    test('records a positive loyalty transaction for the order', () async {
      final order = unwrap(
        await orders.placeOrder(employee, quantities: {'svc-galon': 1}),
      );
      final history = unwrap(await loyalty.listMyTransactions(employee));
      expect(history.first.amount, 20);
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
