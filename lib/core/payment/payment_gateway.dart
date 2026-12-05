import '../../models/app_user.dart';
import '../../models/order.dart';
import '../result.dart';

/// Where a payment stands, as told by the payment provider.
enum PaymentState {
  /// Money received.
  paid,

  /// Started but not paid yet (e.g. bank transfer waiting for the transfer).
  pending,

  /// Failed, denied or expired.
  failed,

  /// Never started: the payment screen was closed before choosing a method.
  unpaid,
}

/// The result of showing the payment screen for one order.
class PaymentAttempt {
  const PaymentAttempt({required this.paymentRef, required this.state});

  /// The provider's reference, to check the payment again later.
  final String paymentRef;
  final PaymentState state;
}

/// Takes payments. The web build uses Midtrans Snap
/// (`midtrans_payment_gateway_web.dart`); tests and other platforms use
/// [SimulatedPaymentGateway].
abstract interface class PaymentGateway {
  /// Shows the payment screen for [order] and waits until it closes.
  /// The returned state comes from the provider's server, not the screen.
  Future<Result<PaymentAttempt>> pay({
    required Order order,
    required AppUser payer,
  });

  /// Asks the provider again, e.g. after a bank transfer.
  Future<Result<PaymentState>> checkStatus(String paymentRef);
}

/// Pays instantly, without a real provider. For tests and platforms that
/// have no payment integration yet.
class SimulatedPaymentGateway implements PaymentGateway {
  SimulatedPaymentGateway({this.result = PaymentState.paid});

  /// What [pay] and [checkStatus] answer. Tests change it.
  PaymentState result;
  int _count = 0;

  @override
  Future<Result<PaymentAttempt>> pay({
    required Order order,
    required AppUser payer,
  }) async => Result.ok(
    PaymentAttempt(paymentRef: 'SIM-${order.id}-${++_count}', state: result),
  );

  @override
  Future<Result<PaymentState>> checkStatus(String paymentRef) async =>
      Result.ok(result);
}
