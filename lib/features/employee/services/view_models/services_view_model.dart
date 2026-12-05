import 'package:flutter/foundation.dart';

import '../../../../core/loyalty/loyalty_rules.dart';
import '../../../../core/payment/payment_gateway.dart';
import '../../../../core/result.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../data/repositories/service_repository.dart';
import '../../../../models/app_user.dart';
import '../../../../models/order.dart';
import '../../../../models/service_item.dart';

/// One line in the cart.
class CartLine {
  const CartLine({required this.item, required this.quantity});

  final ServiceItem item;
  final int quantity;

  int get subtotal => item.priceRupiah * quantity;
}

/// State and actions for the Layanan page: catalog, cart and order history.
/// Services are paid in Rupiah through the [PaymentGateway] and earn
/// loyalty points once paid.
class ServicesViewModel extends ChangeNotifier {
  ServicesViewModel({
    required this.user,
    required this._services,
    required this._orders,
    required this._payments,
  });

  final AppUser user;
  final ServiceRepository _services;
  final OrderRepository _orders;
  final PaymentGateway _payments;
  bool _disposed = false;

  bool isLoading = false;
  AppFailure? loadError;

  List<ServiceItem> _catalog = const [];
  List<Order> orders = const [];

  /// Null means "Semua" (all categories).
  ServiceCategory? selectedCategory;

  /// ServiceItem id -> quantity.
  final Map<String, int> _cart = {};
  bool isPlacingOrder = false;

  /// Id of the order whose payment is being checked, if any.
  String? checkingOrderId;

  // ---------- catalog ----------

  /// Categories that have at least one service.
  List<ServiceCategory> get categories => ServiceCategory.values
      .where((c) => _catalog.any((s) => s.category == c))
      .toList();

  List<ServiceItem> get visibleServices => selectedCategory == null
      ? _catalog
      : _catalog.where((s) => s.category == selectedCategory).toList();

  void selectCategory(ServiceCategory? category) {
    selectedCategory = category;
    _notify();
  }

  // ---------- cart ----------

  int quantityOf(ServiceItem item) => _cart[item.id] ?? 0;

  void increment(ServiceItem item) {
    _cart.update(item.id, (q) => q + 1, ifAbsent: () => 1);
    _notify();
  }

  void decrement(ServiceItem item) {
    final quantity = quantityOf(item);
    if (quantity <= 1) {
      _cart.remove(item.id);
    } else {
      _cart[item.id] = quantity - 1;
    }
    _notify();
  }

  List<CartLine> get cartLines => [
    for (final MapEntry(key: id, value: quantity) in _cart.entries)
      if (_catalog.where((s) => s.id == id).firstOrNull case final item?)
        CartLine(item: item, quantity: quantity),
  ];

  int get cartCount => _cart.values.fold(0, (sum, q) => sum + q);
  int get cartTotal => cartLines.fold(0, (sum, line) => sum + line.subtotal);
  bool get isCartEmpty => _cart.isEmpty;

  /// Points this cart will earn. The repository decides the final number.
  int get pointsToEarn => LoyaltyRules.pointsForPurchase(cartTotal);
  bool get canPlaceOrder => !isCartEmpty && !isPlacingOrder;

  // ---------- loading and ordering ----------

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    final (catalog, history) = await (
      _services.listServicesInMyBuilding(user),
      _orders.listOrders(user),
    ).wait;
    switch (catalog) {
      case Ok(:final value):
        _catalog = value;
      case Err(:final failure):
        loadError = failure;
    }
    if (history case Ok(:final value)) orders = value;
    isLoading = false;
    _notify();
  }

  /// Turns the cart into an order and pays for it. The returned order's
  /// status says how it went: pending (paid), awaitingPayment (pay later,
  /// e.g. bank transfer) or cancelled (the cart is kept to try again).
  Future<Result<Order>> placeOrder() async {
    isPlacingOrder = true;
    _notify();
    final result = await _checkout();
    if (result case Ok(:final value)
        when value.status != OrderStatus.cancelled) {
      _cart.clear();
    }
    await _reloadOrders();
    isPlacingOrder = false;
    _notify();
    return result;
  }

  Future<Result<Order>> _checkout() async {
    final Order order;
    switch (await _orders.placeOrder(user, quantities: Map.of(_cart))) {
      case Ok(:final value):
        order = value;
      case Err(:final failure):
        return Result.err(failure);
    }
    switch (await _payments.pay(order: order, payer: user)) {
      case Ok(:final value):
        return _orders.recordPayment(
          user,
          orderId: order.id,
          paymentRef: value.paymentRef,
          state: value.state,
        );
      case Err(:final failure):
        // The payment could not start: drop this order, keep the cart.
        await _orders.recordPayment(
          user,
          orderId: order.id,
          state: PaymentState.failed,
        );
        return Result.err(failure);
    }
  }

  /// Asks the payment provider again about an order waiting for payment.
  Future<Result<Order>> checkPayment(Order order) async {
    final ref = order.paymentRef;
    if (ref == null) return Result.ok(order);
    checkingOrderId = order.id;
    _notify();
    final Result<Order> result;
    switch (await _payments.checkStatus(ref)) {
      case Ok(:final value):
        result = await _orders.recordPayment(
          user,
          orderId: order.id,
          paymentRef: ref,
          // A started payment that is not found yet is still waiting.
          state: value == PaymentState.unpaid ? PaymentState.pending : value,
        );
      case Err(:final failure):
        result = Result.err(failure);
    }
    await _reloadOrders();
    checkingOrderId = null;
    _notify();
    return result;
  }

  Future<void> _reloadOrders() async {
    if (await _orders.listOrders(user) case Ok(:final value)) orders = value;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
