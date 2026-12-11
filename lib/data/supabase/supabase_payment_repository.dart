import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/delivery/delivery_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';
import '../repositories/payment_repository.dart';
import 'supabase_support.dart';

/// Midtrans payments through the "midtrans" Supabase Edge Function, which
/// holds the Midtrans Server Key (see supabase/functions/midtrans).
class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(this._client, this._changes);
  final SupabaseClient _client;
  final PointsChanges _changes;

  static const _function = 'midtrans';

  /// Must match FINISH_URL in the Edge Function.
  @override
  String get finishUrl => 'https://gedung-pintar.vercel.app/pembayaran-selesai';

  @override
  Future<Result<PaymentCheckout>> startCheckout(
    AppUser requester, {
    required Map<String, int> quantities,
    DeliveryChoice? delivery,
  }) async {
    if (quantities.isEmpty) {
      return const Result.err(ValidationFailure('Keranjang masih kosong.'));
    }
    return _call(
      {
        'action': 'checkout',
        'items': [
          for (final MapEntry(key: id, value: quantity) in quantities.entries)
            {'service_id': id, 'quantity': quantity},
        ],
        if (delivery != null) 'delivery': delivery.toJson(),
      },
      (data) => PaymentCheckout(
        orderId: '${data['order_id']}',
        paymentUrl: data['payment_url'] as String,
      ),
    );
  }

  @override
  Future<Result<PaymentCheckout>> changeMethod(
    AppUser requester,
    String orderId,
  ) => _call(
    {'action': 'change_method', 'order_id': int.tryParse(orderId) ?? orderId},
    (data) => PaymentCheckout(
      orderId: '${data['order_id']}',
      paymentUrl: data['payment_url'] as String,
    ),
  );

  @override
  Future<Result<OrderStatus>> checkPayment(
    AppUser requester,
    String orderId, {
    bool cancelIfNotStarted = false,
  }) async {
    final result = await _call({
      'action': 'status',
      'order_id': int.tryParse(orderId) ?? orderId,
      'cancel_if_not_started': cancelIfNotStarted,
    }, (data) => orderStatusFromDb(data['status'] as String));
    // Paid orders add points: let the balance on screen refresh.
    if (result case Ok(value: OrderStatus.pending)) _changes.notify();
    return result;
  }

  Future<Result<T>> _call<T>(
    Map<String, Object?> body,
    T Function(Map<String, dynamic> data) parse,
  ) async {
    try {
      final response = await _client.functions.invoke(_function, body: body);
      return Result.ok(parse(response.data as Map<String, dynamic>));
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map && details['error'] is String
          ? details['error'] as String
          : null;
      return Result.err(
        message == null ? const PaymentFailure() : PaymentFailure(message),
      );
    } catch (_) {
      return const Result.err(ServerFailure());
    }
  }
}
