import '../../core/delivery/delivery_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';

/// An online payment that was started: the order waits for payment and
/// [paymentUrl] is the payment page to show.
class PaymentCheckout {
  const PaymentCheckout({required this.orderId, required this.paymentUrl});

  final String orderId;
  final String paymentUrl;
}

/// Online payment of services (Midtrans), used by the mobile app.
/// The website keeps paying at the counter (OrderRepository.placeOrder).
abstract interface class PaymentRepository {
  /// The payment page goes here when the buyer is done. The app closes the
  /// payment screen when it sees this address.
  String get finishUrl;

  /// Creates an order waiting for payment ([OrderStatus.awaitingPayment])
  /// and opens a payment for it. Points are added only once it is paid.
  ///
  /// [quantities] maps a ServiceItem id to how many to buy.
  Future<Result<PaymentCheckout>> startCheckout(
    AppUser requester, {
    required Map<String, int> quantities,
    DeliveryChoice? delivery,
  });

  /// Opens a fresh payment page for an order that is still waiting for
  /// payment, so the buyer can pick another payment method. The order keeps
  /// its original deadline ([Order.paymentWindow]).
  Future<Result<PaymentCheckout>> changeMethod(
    AppUser requester,
    String orderId,
  );

  /// Asks the payment provider how the order's payment stands and returns
  /// the order's new status: [OrderStatus.pending] once paid (points
  /// added), [OrderStatus.awaitingPayment] while waiting, or
  /// [OrderStatus.cancelled].
  ///
  /// With [cancelIfNotStarted], an order whose payment page was closed
  /// before choosing a payment method is cancelled.
  Future<Result<OrderStatus>> checkPayment(
    AppUser requester,
    String orderId, {
    bool cancelIfNotStarted = false,
  });
}
