import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../../../data/repositories/loyalty_repository.dart';
import '../../../../data/repositories/reward_repository.dart';
import '../../../../models/app_user.dart';
import '../../../../models/reward_item.dart';
import '../../../../models/reward_redemption.dart';

/// State and actions for the Loyalty Shop.
class RewardsViewModel extends ChangeNotifier {
  RewardsViewModel({
    required this.user,
    required this._rewards,
    required this._loyalty,
  }) {
    // Points can change elsewhere (a purchase, a streak bonus).
    _subscription = _loyalty.changes.listen((_) => _refreshBalance());
  }

  final AppUser user;
  final RewardRepository _rewards;
  final LoyaltyRepository _loyalty;
  late final StreamSubscription<void> _subscription;
  bool _disposed = false;

  bool isLoading = false;
  AppFailure? loadError;
  List<RewardItem> rewards = const [];
  List<RewardRedemption> vouchers = const [];
  int balance = 0;

  /// The reward being redeemed, to show a spinner on its card.
  String? redeemingId;

  bool canAfford(RewardItem reward) => balance >= reward.costPoints;
  int shortfall(RewardItem reward) => reward.costPoints - balance;

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    final (list, mine, account) = await (
      _rewards.listRewardsInMyBuilding(user),
      _rewards.listMyRedemptions(user),
      _loyalty.getMyAccount(user),
    ).wait;
    switch (list) {
      case Ok(:final value):
        rewards = value;
      case Err(:final failure):
        loadError = failure;
    }
    if (mine case Ok(:final value)) vouchers = value;
    if (account case Ok(:final value)) balance = value.points;
    isLoading = false;
    _notify();
  }

  /// Spends points on [reward]. The repository checks the balance again.
  Future<Result<RewardRedemption>> redeem(RewardItem reward) async {
    redeemingId = reward.id;
    _notify();
    final result = await _rewards.redeem(user, rewardId: reward.id);
    if (result is Ok) {
      if (await _rewards.listMyRedemptions(user) case Ok(:final value)) {
        vouchers = value;
      }
    }
    await _refreshBalance(notify: false);
    redeemingId = null;
    _notify();
    return result;
  }

  Future<void> _refreshBalance({bool notify = true}) async {
    if (await _loyalty.getMyAccount(user) case Ok(:final value)) {
      balance = value.points;
    }
    if (notify) _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
