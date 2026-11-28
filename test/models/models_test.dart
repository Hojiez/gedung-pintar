import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/loyalty/loyalty_rules.dart';
import 'package:gedung_pintar/models/order.dart';
import 'package:gedung_pintar/models/service_item.dart';

void main() {
  final order = Order(
    id: 'o1',
    userId: 'u1',
    buildingId: 'b1',
    items: const [
      OrderLine(
        serviceItemId: 's1',
        name: 'Galon',
        priceRupiah: 20000,
        quantity: 2,
      ),
      OrderLine(
        serviceItemId: 's2',
        name: 'Snack',
        priceRupiah: 5000,
        quantity: 3,
      ),
    ],
    status: OrderStatus.pending,
    createdAt: DateTime(2026, 1, 1),
    pointsEarned: 55,
  );

  test('totalRupiah sums price x quantity of every line', () {
    expect(order.totalRupiah, 55000);
  });

  test('copyWith changes status and keeps everything else', () {
    final done = order.copyWith(status: OrderStatus.done);
    expect(done.status, OrderStatus.done);
    expect(done.pointsEarned, 55);
    expect(done.totalRupiah, order.totalRupiah);
  });

  group('LoyaltyRules', () {
    test('1 point per Rp10.000, rounded down', () {
      expect(LoyaltyRules.pointsForPurchase(20000), 2);
      expect(LoyaltyRules.pointsForPurchase(45000), 4);
      expect(LoyaltyRules.pointsForPurchase(9999), 0);
    });

    test('streak bonus grows 20, 30, 40 then stays at 50', () {
      expect([1, 2, 3, 4, 10].map(LoyaltyRules.streakBonus), [
        20,
        30,
        40,
        50,
        50,
      ]);
    });
  });

  test('ServiceItem rejects a negative price', () {
    expect(
      () => ServiceItem(
        id: 's',
        buildingId: 'b1',
        name: 'Bad',
        priceRupiah: -1,
        category: ServiceCategory.galon,
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}
