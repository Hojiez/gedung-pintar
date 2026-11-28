/// One line in the points history.
/// [amount] is positive when points are earned and negative when spent.
class LoyaltyTransaction {
  const LoyaltyTransaction({
    required this.userId,
    required this.amount,
    required this.reason,
    required this.createdAt,
  });

  final String userId;
  final int amount;
  final String reason;
  final DateTime createdAt;
}
