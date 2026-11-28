import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/reward_item.dart';
import '../../models/reward_redemption.dart';

/// The Loyalty Shop: rewards bought with points.
abstract interface class RewardRepository {
  /// Rewards offered in the requester's building, cheapest first.
  Future<Result<List<RewardItem>>> listRewardsInMyBuilding(AppUser requester);

  /// Spends points on a reward and returns a voucher.
  /// Fails with [InsufficientPoints] if the balance is too low; then
  /// nothing changes.
  Future<Result<RewardRedemption>> redeem(
    AppUser requester, {
    required String rewardId,
  });

  /// The requester's own vouchers. Newest first.
  Future<Result<List<RewardRedemption>>> listMyRedemptions(AppUser requester);
}
