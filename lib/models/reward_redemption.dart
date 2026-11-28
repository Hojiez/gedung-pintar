/// A reward a user bought with points, with the voucher code to show.
class RewardRedemption {
  const RewardRedemption({
    required this.id,
    required this.userId,
    required this.buildingId,
    required this.rewardId,
    required this.rewardName,
    required this.costPoints,
    required this.voucherCode,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String buildingId;
  final String rewardId;
  final String rewardName;
  final int costPoints;
  final String voucherCode;
  final DateTime createdAt;
}
