/// A company (PT) renting floors in a building.
class Company {
  const Company({
    required this.id,
    required this.buildingId,
    required this.name,
    required this.floors,
  });

  final String id;
  final String buildingId;
  final String name;

  /// Floor numbers this company occupies, e.g. [3, 4].
  final List<int> floors;
}
