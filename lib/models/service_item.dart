/// Kinds of services the building offers.
enum ServiceCategory { galon, vending, market, laundry }

/// Something a user can buy with money (Rupiah). Buying earns points.
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.buildingId,
    required this.name,
    required this.priceRupiah,
    required this.category,
  }) : assert(priceRupiah >= 0, 'Price must not be negative');

  final String id;
  final String buildingId;
  final String name;
  final int priceRupiah;
  final ServiceCategory category;
}
