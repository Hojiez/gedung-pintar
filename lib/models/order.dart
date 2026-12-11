import '../core/delivery/delivery_rules.dart';

enum OrderStatus {
  /// Paid online (mobile app) but the payment is not confirmed yet.
  /// No points yet.
  awaitingPayment,

  /// Paid, waiting to be handed over.
  pending,

  /// Handed over.
  done,

  /// The online payment was closed, failed or expired. No points.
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
    this.paymentUrl,
    this.deliveryMode = DeliveryMode.regular,
    this.deliverySlot,
    this.deliveryFee = 0,
  });

  final String id;
  final String userId;
  final String buildingId;
  final List<OrderLine> items;
  final OrderStatus status;
  final DateTime createdAt;

  /// Loyalty points for this purchase, given once it is paid.
  final int pointsEarned;

  /// The Midtrans payment page, while an online payment is open.
  final String? paymentUrl;

  final DeliveryMode deliveryMode;

  /// Start of the one hour delivery slot (regular delivery), if one was picked.
  final DateTime? deliverySlot;

  /// Extra charge for instant delivery; 0 otherwise.
  final int deliveryFee;

  /// An unpaid order is cancelled this long after it was created. Must match
  /// PAYMENT_WINDOW_MIN in supabase/functions/midtrans.
  static const paymentWindow = Duration(minutes: 10);

  DateTime get paymentDeadline => createdAt.add(paymentWindow);

  bool get isPaid =>
      status == OrderStatus.pending || status == OrderStatus.done;

  /// Price of the products alone, without the delivery fee.
  int get subtotalRupiah => items.fold(0, (sum, line) => sum + line.subtotal);

  /// Total to pay in Rupiah: products plus delivery fee.
  int get totalRupiah => subtotalRupiah + deliveryFee;

  Order copyWith({OrderStatus? status}) => Order(
    id: id,
    userId: userId,
    buildingId: buildingId,
    items: items,
    status: status ?? this.status,
    createdAt: createdAt,
    pointsEarned: pointsEarned,
    paymentUrl: paymentUrl,
    deliveryMode: deliveryMode,
    deliverySlot: deliverySlot,
    deliveryFee: deliveryFee,
  );
}
