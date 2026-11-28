enum OrderStatus { pending, done }

/// One product line inside an order.
/// The name and price are copied from the ServiceItem at order time, so
/// old orders keep their original price if the catalog changes later.
class OrderLine {
  const OrderLine({
    required this.serviceItemId,
    required this.name,
    required this.priceRupiah,
    required this.quantity,
  }) : assert(quantity > 0, 'Quantity must be positive');

  final String serviceItemId;
  final String name;
  final int priceRupiah;
  final int quantity;

  int get subtotal => priceRupiah * quantity;
}

/// A purchase of building services, paid in Rupiah.
class Order {
  const Order({
    required this.id,
    required this.userId,
    required this.buildingId,
    required this.items,
    required this.status,
    required this.createdAt,
    required this.pointsEarned,
  });

  final String id;
  final String userId;
  final String buildingId;
  final List<OrderLine> items;
  final OrderStatus status;
  final DateTime createdAt;

  /// Loyalty points given for this purchase.
  final int pointsEarned;

  /// Total price of the whole order in Rupiah.
  int get totalRupiah => items.fold(0, (sum, line) => sum + line.subtotal);

  Order copyWith({OrderStatus? status}) => Order(
    id: id,
    userId: userId,
    buildingId: buildingId,
    items: items,
    status: status ?? this.status,
    createdAt: createdAt,
    pointsEarned: pointsEarned,
  );
}
