import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/loyalty_account.dart';
import 'package:gedung_pintar/models/order.dart';
import 'package:gedung_pintar/models/service_item.dart';

void main() {
  group('Order', () {
    final order = Order(
      id: 'o1',
      userId: 'u1',
      buildingId: 'b1',
      items: const [
        OrderLine(
          serviceItemId: 's1',
          name: 'Galon',
          pricePoints: 20,
          quantity: 2,
        ),
        OrderLine(
          serviceItemId: 's2',
          name: 'Snack',
          pricePoints: 5,
          quantity: 3,
        ),
      ],
      status: OrderStatus.pending,
      createdAt: DateTime(2026, 1, 1),
    );

    test('totalPoints sums price x quantity of every line', () {
      expect(order.totalPoints, 55);
    });

    test('copyWith changes status and keeps everything else', () {
      final done = order.copyWith(status: OrderStatus.done);
      expect(done.status, OrderStatus.done);
      expect(done.id, order.id);
      expect(done.totalPoints, order.totalPoints);
    });

    test('an empty order costs 0 points', () {
      final empty = Order(
        id: 'o2',
        userId: 'u1',
        buildingId: 'b1',
        items: const [],
        status: OrderStatus.pending,
        createdAt: DateTime(2026, 1, 1),
      );
      expect(empty.totalPoints, 0);
    });
  });

  test('LoyaltyAccount.copyWith updates points only', () {
    const account = LoyaltyAccount(userId: 'u1', points: 100);
    final updated = account.copyWith(points: 60);
    expect(updated.points, 60);
    expect(updated.userId, 'u1');
  });

  test('building admin has no company', () {
    const admin = AppUser(
      id: 'u0',
      buildingId: 'b1',
      companyId: null,
      role: UserRole.adminGedung,
      name: 'Admin Demo',
    );
    expect(admin.companyId, isNull);
  });

  test('ServiceItem rejects a negative price', () {
    expect(
      () => ServiceItem(
        id: 's',
        buildingId: 'b1',
        name: 'Bad',
        pricePoints: -1,
        category: ServiceCategory.galon,
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}
