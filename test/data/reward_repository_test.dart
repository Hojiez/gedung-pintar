import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/result.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_reward_repository.dart';
import 'package:gedung_pintar/models/app_user.dart';
import 'package:gedung_pintar/models/reward_item.dart';

import '../helpers.dart';

void main() {
  late MockDatabase db;
  late MockRewardRepository rewards;
  late MockLoyaltyRepository loyalty;
  late AppUser employee;

  setUp(() {
    db = freshDb();
    rewards = MockRewardRepository(db, random: Random(1));
    loyalty = MockLoyaltyRepository(db);
    employee = userById(db, 'user-emp-a1'); // 150 points
  });

  group('points deduction', () {
    test('redeeming deducts the cost and issues a voucher', () async {
      final voucher = unwrap(
        await rewards.redeem(employee, rewardId: 'rwd-laundry'),
      ); // 100

      expect(voucher.costPoints, 100);
      expect(voucher.voucherCode, matches(RegExp(r'^GP-[A-Z2-9]{6}$')));
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 50);
      expect(
        unwrap(await rewards.listMyRedemptions(employee)).single.id,
        voucher.id,
      );
    });

    test('records a negative loyalty transaction', () async {
      unwrap(await rewards.redeem(employee, rewardId: 'rwd-coffee')); // 150
      final history = unwrap(await loyalty.listMyTransactions(employee));
      expect(history.first.amount, -150);
      expect(history.first.reason, contains('Voucher Kopi'));
    });

    test('spending the exact balance leaves 0 points', () async {
      unwrap(await rewards.redeem(employee, rewardId: 'rwd-coffee')); // 150
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 0);
    });
  });

  group('rejection when the balance is too low', () {
    test('rejects and changes nothing', () async {
      final result = await rewards.redeem(
        employee,
        rewardId: 'rwd-parking',
      ); // 200

      final failure = failureOf(result);
      expect(failure, isA<InsufficientPoints>());
      failure as InsufficientPoints;
      expect(failure.required, 200);
      expect(failure.available, 150);

      expect(unwrap(await loyalty.getMyAccount(employee)).points, 150);
      expect(unwrap(await loyalty.listMyTransactions(employee)), hasLength(1));
      expect(unwrap(await rewards.listMyRedemptions(employee)), isEmpty);
    });

    test('rejects a second redemption once the balance runs out', () async {
      unwrap(
        await rewards.redeem(employee, rewardId: 'rwd-laundry'),
      ); // 50 left
      expect(
        failureOf(await rewards.redeem(employee, rewardId: 'rwd-laundry')),
        isA<InsufficientPoints>(),
      );
      expect(unwrap(await loyalty.getMyAccount(employee)).points, 50);
    });
  });

  test(
    'only rewards of the user\'s building are listed or redeemable',
    () async {
      db.rewards.add(
        const RewardItem(
          id: 'rwd-other',
          buildingId: 'bld-2',
          name: 'Hadiah Gedung Lain',
          description: '',
          costPoints: 1,
          category: RewardCategory.food,
        ),
      );
      final list = unwrap(await rewards.listRewardsInMyBuilding(employee));
      expect(list.map((r) => r.id), isNot(contains('rwd-other')));
      expect(list.first.costPoints <= list.last.costPoints, isTrue);
      expect(
        failureOf(await rewards.redeem(employee, rewardId: 'rwd-other')),
        isA<NotFound>(),
      );
    },
  );
}
