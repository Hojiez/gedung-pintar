import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/delivery/delivery_rules.dart';
import 'package:gedung_pintar/data/mock/mock_order_repository.dart';

import '../helpers.dart';

void main() {
  group('delivery slots', () {
    test('only office hours on working days, and only later than now', () {
      final monday = DateTime(2026, 2, 2); // freshDb clock is Sunday 1 Feb
      final saturday = DateTime(2026, 2, 7);

      final all = DeliveryRules.slotsOn(monday, DateTime(2026, 2, 1, 8));
      expect(all.map((s) => s.hour), [9, 10, 11, 12, 13, 14, 15, 16]);

      final late = DeliveryRules.slotsOn(monday, DateTime(2026, 2, 2, 15, 30));
      expect(late.map((s) => s.hour), [16]);

      expect(DeliveryRules.slotsOn(saturday, DateTime(2026, 2, 1)), isEmpty);
    });

    test('days skips the weekend and a day with no slot left', () {
      // Friday 16:30: no slot left today, so Monday is first.
      final days = DeliveryRules.days(DateTime(2026, 2, 6, 16, 30));
      expect(days.first, DateTime(2026, 2, 9));
      expect(days.every(DeliveryRules.isWorkday), isTrue);
      expect(days.length, DeliveryRules.daysAhead);
    });
  });

  group('instant delivery', () {
    test('below Rp50.000 it costs Rp10.000, from Rp50.000 it is free', () async {
      final db = freshDb();
      final orders = MockOrderRepository(db);
      final employee = userById(db, 'user-emp-a1');

      // 2 x galon = Rp40.000: fee applies.
      final small = unwrap(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 2},
          delivery: const DeliveryChoice.instant(),
        ),
      );
      expect(small.deliveryMode, DeliveryMode.instant);
      expect(small.deliveryFee, DeliveryRules.instantFee);
      expect(small.totalRupiah, 50000);

      // 3 x galon = Rp60.000: free. Points come from the products only.
      final big = unwrap(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 3},
          delivery: const DeliveryChoice.instant(),
        ),
      );
      expect(big.deliveryFee, 0);
      expect(big.totalRupiah, 60000);
      expect(big.pointsEarned, 6);
    });

    test('only 3 instant orders can be live at once', () async {
      final db = freshDb();
      final orders = MockOrderRepository(db);
      final employee = userById(db, 'user-emp-a1');
      for (var i = 0; i < DeliveryRules.instantCapacity; i++) {
        unwrap(
          await orders.placeOrder(
            employee,
            quantities: {'svc-galon': 1},
            delivery: const DeliveryChoice.instant(),
          ),
        );
      }
      failureOf(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 1},
          delivery: const DeliveryChoice.instant(),
        ),
      );
      final load = unwrap(
        await orders.deliveryLoad(
          employee,
          from: DateTime(2026, 2, 1),
          to: DateTime(2026, 2, 15),
        ),
      );
      expect(load.instantFull, isTrue);
    });
  });

  group('regular slots', () {
    test('a slot outside office hours, or too soon, is refused', () async {
      final db = freshDb(); // Sunday 1 Feb 2026, 08:00
      final orders = MockOrderRepository(db);
      final employee = userById(db, 'user-emp-a1');

      failureOf(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 1},
          delivery: DeliveryChoice.regular(DateTime(2026, 2, 2, 20)),
        ),
      );
      final ok = unwrap(
        await orders.placeOrder(
          employee,
          quantities: {'svc-galon': 1},
          delivery: DeliveryChoice.regular(DateTime(2026, 2, 2, 10)),
        ),
      );
      expect(ok.deliverySlot, DateTime(2026, 2, 2, 10));
      expect(ok.deliveryFee, 0);
    });

    test('a slot holds 10 orders, the 11th is refused', () async {
      final db = freshDb();
      final orders = MockOrderRepository(db);
      final employee = userById(db, 'user-emp-a1');
      final slot = DateTime(2026, 2, 2, 11);
      for (var i = 0; i < DeliveryRules.slotCapacity; i++) {
        unwrap(
          await orders.placeOrder(
            employee,
            quantities: {'svc-snack': 1},
            delivery: DeliveryChoice.regular(slot),
          ),
        );
      }
      failureOf(
        await orders.placeOrder(
          employee,
          quantities: {'svc-snack': 1},
          delivery: DeliveryChoice.regular(slot),
        ),
      );
      final load = unwrap(
        await orders.deliveryLoad(
          employee,
          from: DateTime(2026, 2, 1),
          to: DateTime(2026, 2, 15),
        ),
      );
      expect(load.slotFull(slot), isTrue);
      expect(load.slotFull(DateTime(2026, 2, 2, 12)), isFalse);
    });
  });
}
