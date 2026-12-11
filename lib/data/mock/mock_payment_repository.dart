import '../../core/delivery/delivery_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';
import '../repositories/payment_repository.dart';
import 'mock_order_repository.dart';

/// Online payment without a real provider, for tests.
/// [nextResult] is what the "provider" says when the payment is checked:
/// [OrderStatus.pending] (paid), [OrderStatus.awaitingPayment] (waiting)
/// or [OrderStatus.cancelled]. Null means the payment page was closed
/// before choosing a payment method.
class MockPaymentRepository implements PaymentRepository {
  MockPaymentRepository(this._orders, {this.nextResult = OrderStatus.pending});

  final MockOrderRepository _orders;
  OrderStatus? nextResult;

  @override
  String get finishUrl => 'https://example.test/pembayaran-selesai';

  @override
  Future<Result<PaymentCheckout>> startCheckout(
    AppUser requester, {
    required Map<String, int> quantities,
    DeliveryChoice? delivery,
  }) async {
    final result = await _orders.createOrder(
      requester,
      quantities: quantities,
      paid: false,
      delivery: delivery,
    );
    return switch (result) {
      Ok(value: final order) => Result.ok(
        PaymentCheckout(orderId: order.id, paymentUrl: order.paymentUrl!),
      ),
      Err(:final failure) => Result.err(failure),
    };
  }

  @override
  Future<Result<PaymentCheckout>> changeMethod(
    AppUser requester,
    String orderId,
  ) async {
    final order = _orders.byId(orderId);
    if (order == null || order.status != OrderStatus.awaitingPayment) {
      return const Result.err(NotFound('Pesanan tidak sedang menunggu bayar.'));
    }
    return Result.ok(
      PaymentCheckout(orderId: order.id, paymentUrl: order.paymentUrl!),
    );
  }

  @override
  Future<Result<OrderStatus>> checkPayment(
    AppUser requester,
    String orderId, {
    bool cancelIfNotStarted = false,
  }) {
    final result =
        nextResult ??
        (cancelIfNotStarted
            ? OrderStatus.cancelled
            : OrderStatus.awaitingPayment);
    return _orders.applyPayment(orderId, result: result);
  }
}
