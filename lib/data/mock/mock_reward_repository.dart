import 'dart:math';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_transaction.dart';
import '../../models/reward_item.dart';
import '../../models/reward_redemption.dart';
import '../repositories/reward_repository.dart';
import 'mock_database.dart';

class MockRewardRepository implements RewardRepository {
  MockRewardRepository(this._db, {Random? random})
    : _random = random ?? Random.secure();

  final MockDatabase _db;
  final Random _random;

  @override
  Future<Result<List<RewardItem>>> listRewardsInMyBuilding(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    final list =
        _db.rewards.where((r) => r.buildingId == requester.buildingId).toList()
          ..sort((a, b) => a.costPoints.compareTo(b.costPoints));
    return Result.ok(List.unmodifiable(list));
  }

  @override
  Future<Result<RewardRedemption>> redeem(
    AppUser requester, {
    required String rewardId,
  }) async {
    await _db.simulateLatency();

    // 1. Validate first, without changing any data.
    final reward = _db.rewards
        .where((r) => r.id == rewardId && r.buildingId == requester.buildingId)
        .firstOrNull;
    if (reward == null) {
      return const Result.err(NotFound('Hadiah tidak ditemukan.'));
    }
    final account = _db.loyaltyAccounts[requester.id];
    if (account == null) {
      return const Result.err(NotFound('Akun poin tidak ditemukan.'));
    }
    if (account.points < reward.costPoints) {
      return Result.err(
        InsufficientPoints(
          required: reward.costPoints,
          available: account.points,
        ),
      );
    }

    // 2. Deduct, record and issue the voucher together.
    // With Supabase this becomes one database function (RPC).
    final now = _db.now();
    _db.loyaltyAccounts[requester.id] = account.copyWith(
      points: account.points - reward.costPoints,
    );
    _db.loyaltyTransactions.add(
      LoyaltyTransaction(
        userId: requester.id,
        amount: -reward.costPoints,
        reason: 'Tukar: ${reward.name}',
        createdAt: now,
      ),
    );
    final redemption = RewardRedemption(
      id: _db.nextId('rdm'),
      userId: requester.id,
      buildingId: requester.buildingId,
      rewardId: reward.id,
      rewardName: reward.name,
      costPoints: reward.costPoints,
      voucherCode: _voucherCode(),
      createdAt: now,
    );
    _db
      ..redemptions.add(redemption)
      ..markChanged('loyalty');
    return Result.ok(redemption);
  }

  @override
  Future<Result<List<RewardRedemption>>> listMyRedemptions(
    AppUser requester,
  ) async {
    await _db.simulateLatency();
    final list = _db.redemptions.where((r) => r.userId == requester.id).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Result.ok(List.unmodifiable(list));
  }

  /// "GP-" + 6 characters, without look-alikes such as 0/O and 1/I.
  String _voucherCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final code = List.generate(
      6,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    );
    return 'GP-${code.join()}';
  }
}
