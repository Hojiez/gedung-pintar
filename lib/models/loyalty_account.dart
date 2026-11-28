/// The current points balance of one user.
class LoyaltyAccount {
  const LoyaltyAccount({required this.userId, required this.points});

  final String userId;
  final int points;

  LoyaltyAccount copyWith({int? points}) =>
      LoyaltyAccount(userId: userId, points: points ?? this.points);
}
