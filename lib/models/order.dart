enum OrderStatus {
  /// Created, waiting for the payment to be confirmed. No points yet.
  awaitingPayment,

  /// Paid, waiting to be handed over.
  pending,

  /// Handed over.
  done,

  /// Payment closed, failed or expired. No points.
  cancelled,
}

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
    this.paymentRef,
  });

  final String id;
  final String userId;
  final String buildingId;
  final List<OrderLine> items;
  final OrderStatus status;
  final DateTime createdAt;

  /// Loyalty points for this purchase, given once it is paid.
  final int pointsEarned;

  /// The payment gateway's reference (Midtrans order_id), once a payment
  /// was started. Used to check the payment again later.
  final String? paymentRef;

  bool get isPaid =>
      status == OrderStatus.pending || status == OrderStatus.done;

  /// Total price of the whole order in Rupiah.
  int get totalRupiah => items.fold(0, (sum, line) => sum + line.subtotal);

  Order copyWith({OrderStatus? status, String? paymentRef}) => Order(
    id: id,
    userId: userId,
    buildingId: buildingId,
    items: items,
    status: status ?? this.status,
    createdAt: createdAt,
    pointsEarned: pointsEarned,
    paymentRef: paymentRef ?? this.paymentRef,
  );
}
