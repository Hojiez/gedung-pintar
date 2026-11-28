enum OrderStatus { pending, done }

/// One product line inside an order.
/// The name and price are copied from the ServiceItem at order time, so
/// old orders keep their original price if the catalog changes later.
class OrderLine {
  const OrderLine({
    required this.serviceItemId,
    required this.name,
    required this.pricePoints,
    required this.quantity,
  }) : assert(quantity > 0, 'Quantity must be positive');

  final String serviceItemId;
  final String name;
  final int pricePoints;
  final int quantity;

  int get subtotal => pricePoints * quantity;
}

/// A purchase made by a user with points.
class Order {
  const Order({
    required this.id,
    required this.userId,
    required this.buildingId,
    required this.items,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String buildingId;
  final List<OrderLine> items;
  final OrderStatus status;
  final DateTime createdAt;

  /// Total cost of the whole order in points.
  int get totalPoints => items.fold(0, (sum, line) => sum + line.subtotal);

  Order copyWith({OrderStatus? status}) => Order(
        id: id,
        userId: userId,
        buildingId: buildingId,
        items: items,
        status: status ?? this.status,
        createdAt: createdAt,
      );
}
