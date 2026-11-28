/// Kinds of rewards in the Loyalty Shop.
enum RewardCategory { food, parking, laundry, merchandise }

/// Something in the Loyalty Shop that can be bought with points.
class RewardItem {
  const RewardItem({
    required this.id,
    required this.buildingId,
    required this.name,
    required this.description,
    required this.costPoints,
    required this.category,
  }) : assert(costPoints > 0, 'Cost must be positive');

  final String id;
  final String buildingId;
  final String name;
  final String description;
  final int costPoints;
  final RewardCategory category;
}
