import '../../core/payment/payment_gateway.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';

abstract interface class OrderRepository {
  /// Creates an order for services, waiting for payment
  /// ([OrderStatus.awaitingPayment]). No points are added yet.
  ///
  /// [quantities] maps a ServiceItem id to how many to buy.
  Future<Result<Order>> placeOrder(
    AppUser requester, {
    required Map<String, int> quantities,
  });

  /// Applies what the payment provider says about the requester's order:
  /// - paid: the order becomes [OrderStatus.pending] and its points are
  ///   added (only once, however often this is called);
  /// - pending: it keeps waiting, with [paymentRef] saved to check
  ///   later;
  /// - failed / unpaid: it becomes [OrderStatus.cancelled].
  ///
  /// With Supabase this must run on the server (Midtrans notification
  /// webhook), never trusted from the app.
  Future<Result<Order>> recordPayment(
    AppUser requester, {
    required String orderId,
    String? paymentRef,
    required PaymentState state,
  });

  /// Employees and HR see their own orders.
  /// The building admin sees all orders in their building. Newest first.
  Future<Result<List<Order>>> listOrders(AppUser requester);
}
