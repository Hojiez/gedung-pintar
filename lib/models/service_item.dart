/// Kinds of services the building offers.
enum ServiceCategory { galon, vending, market, laundry }

/// Something a user can buy with points.
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.buildingId,
    required this.name,
    required this.pricePoints,
    required this.category,
  }) : assert(pricePoints >= 0, 'Price must not be negative');

  final String id;
  final String buildingId;
  final String name;
  final int pricePoints;
  final ServiceCategory category;
}
