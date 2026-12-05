import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../models/app_user.dart';
import '../../models/order.dart';
import '../result.dart';
import 'payment_gateway.dart';

PaymentGateway createPaymentGateway() => MidtransPaymentGateway();

/// Midtrans Snap in the browser.
///
/// The secret server key never reaches the browser: our Vercel functions in
/// `api/midtrans/` create the payment and check its status. This class only
/// calls those functions and shows the Snap popup.
class MidtransPaymentGateway implements PaymentGateway {
  MidtransPaymentGateway({this.apiBase = '/api/midtrans'});

  final String apiBase;
  Future<void>? _snapLoaded;

  static const _unavailable = PaymentFailure();

  @override
  Future<Result<PaymentAttempt>> pay({
    required Order order,
    required AppUser payer,
  }) async {
    try {
      await (_snapLoaded ??= _loadSnap());
    } on PaymentFailure catch (failure) {
      _snapLoaded = null; // try again next time
      return Result.err(failure);
    } catch (_) {
      _snapLoaded = null;
      return const Result.err(
        PaymentFailure('Gagal memuat halaman pembayaran Midtrans.'),
      );
    }

    final created = await _request('POST', '$apiBase/create', {
      'items': [
        for (final line in order.items)
          {'id': line.serviceItemId, 'quantity': line.quantity},
      ],
      'customer': {'name': payer.name, 'email': payer.email},
    });
    final (token, ref) = switch (created) {
      Ok(:final value) => (value['token'], value['paymentRef']),
      Err() => (null, null),
    };
    if (token is! String || ref is! String) {
      return Result.err(switch (created) {
        Err(:final failure) => failure,
        Ok() => _unavailable,
      });
    }

    final popupFailed = await _showSnap(token);
    if (popupFailed) {
      return Result.ok(
        PaymentAttempt(paymentRef: ref, state: PaymentState.failed),
      );
    }
    // Whatever the popup said, the server's answer is what counts.
    return switch (await checkStatus(ref)) {
      Ok(:final value) => Result.ok(
        PaymentAttempt(paymentRef: ref, state: value),
      ),
      Err(:final failure) => Result.err(failure),
    };
  }

  @override
  Future<Result<PaymentState>> checkStatus(String paymentRef) async {
    final result = await _request(
      'GET',
      '$apiBase/status?ref=${Uri.encodeQueryComponent(paymentRef)}',
    );
    return switch (result) {
      Ok(:final value) => Result.ok(switch (value['state']) {
        'paid' => PaymentState.paid,
        'pending' => PaymentState.pending,
        'failed' => PaymentState.failed,
        _ => PaymentState.unpaid,
      }),
      Err(:final failure) => Result.err(failure),
    };
  }

  /// Adds snap.js once, with the public client key from our server.
  Future<void> _loadSnap() async {
    if (_snap != null) return;
    final config = await _request('GET', '$apiBase/config');
    final (url, clientKey) = switch (config) {
      Ok(:final value) => (value['snapUrl'], value['clientKey']),
      Err(:final failure) => throw failure,
    };
    if (url is! String || clientKey is! String) {
      throw const PaymentFailure('Pengaturan pembayaran tidak lengkap.');
    }

    final done = Completer<void>();
    final script = web.HTMLScriptElement()
      ..src = url
      ..setAttribute('data-client-key', clientKey);
    script.onload = ((web.Event _) => done.complete()).toJS;
    script.onerror = ((web.Event _) => done.completeError('load')).toJS;
    web.document.head!.append(script);
    await done.future;
  }

  /// Opens the popup and waits until it closes.
  /// Returns true when Snap reported an error.
  Future<bool> _showSnap(String token) {
    final closed = Completer<bool>();
    void finish(bool error) {
      if (!closed.isCompleted) closed.complete(error);
    }

    _snap!.pay(
      token,
      _SnapOptions(
        onSuccess: ((JSAny? _) => finish(false)).toJS,
        onPending: ((JSAny? _) => finish(false)).toJS,
        onError: ((JSAny? _) => finish(true)).toJS,
        onClose: (() => finish(false)).toJS,
      ),
    );
    return closed.future;
  }

  /// Calls one of our functions and returns its JSON body.
  Future<Result<Map<String, dynamic>>> _request(
    String method,
    String url, [
    Map<String, Object?>? body,
  ]) async {
    try {
      final response = await web.window
          .fetch(
            url.toJS,
            web.RequestInit(
              method: method,
              headers:
                  {'Content-Type': 'application/json'}.jsify()!
                      as web.HeadersInit,
              body: body == null ? null : jsonEncode(body).toJS,
            ),
          )
          .toDart;
      final text = (await response.text().toDart).toDart;
      final json = text.isEmpty ? null : jsonDecode(text);
      final data = json is Map<String, dynamic> ? json : <String, dynamic>{};
      if (!response.ok) {
        final message = data['error'];
        return Result.err(
          PaymentFailure(
            message is String
                ? message
                : 'Server pembayaran tidak menjawab (HTTP ${response.status}).',
          ),
        );
      }
      return Result.ok(data);
    } on FormatException {
      return const Result.err(
        PaymentFailure('Server pembayaran tidak ditemukan.'),
      );
    } catch (_) {
      return const Result.err(_unavailable);
    }
  }
}

@JS('snap')
external _Snap? get _snap;

extension type _Snap._(JSObject _) implements JSObject {
  external void pay(String token, _SnapOptions options);
}

extension type _SnapOptions._(JSObject _) implements JSObject {
  external factory _SnapOptions({
    JSFunction onSuccess,
    JSFunction onPending,
    JSFunction onError,
    JSFunction onClose,
  });
}
