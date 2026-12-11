import 'package:flutter/foundation.dart';

import '../../../../core/delivery/delivery_rules.dart';
import '../../../../core/loyalty/loyalty_rules.dart';
import '../../../../core/result.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../data/repositories/payment_repository.dart';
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
/// Services are paid in Rupiah and earn loyalty points: online through
/// [PaymentRepository] when given (mobile app), otherwise at the counter.
class ServicesViewModel extends ChangeNotifier {
  ServicesViewModel({
    required this.user,
    required this._services,
    required this._orders,
    this._payments,
  });

  final AppUser user;
  final ServiceRepository _services;
  final OrderRepository _orders;
  final PaymentRepository? _payments;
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

  /// How full the delivery slots are. If it cannot be loaded, nothing is
  /// shown as full; the database still checks when the order is placed.
  Future<DeliveryLoad> deliveryLoad(DateTime from, DateTime to) async {
    final result = await _orders.deliveryLoad(user, from: from, to: to);
    return result is Ok<DeliveryLoad> ? result.value : const DeliveryLoad();
  }

  /// Pays for the cart (simulated) as one order. The view shows the result.
  Future<Result<Order>> placeOrder({DeliveryChoice? delivery}) async {
    isPlacingOrder = true;
    _notify();
    final result = await _orders.placeOrder(
      user,
      quantities: Map.of(_cart),
      delivery: delivery,
    );
    if (result is Ok) {
      _cart.clear();
      if (await _orders.listOrders(user) case Ok(:final value)) orders = value;
    }
    isPlacingOrder = false;
    _notify();
    return result;
  }

  // ---------- online payment (mobile app) ----------

  /// True when services are paid online (Midtrans) instead of at the
  /// counter.
  bool get paysOnline => _payments != null;

  /// Where the payment page goes when done (closes the payment screen).
  String get paymentFinishUrl => _payments!.finishUrl;

  /// Starts an online payment for the cart. The view then shows the
  /// payment page and calls [finishPayment]. The cart is kept until the
  /// payment goes through.
  Future<Result<PaymentCheckout>> startPayment({DeliveryChoice? delivery}) async {
    isPlacingOrder = true;
    _notify();
    final result = await _payments!.startCheckout(
      user,
      quantities: Map.of(_cart),
      delivery: delivery,
    );
    isPlacingOrder = false;
    _notify();
    return result;
  }

  /// Opens a fresh payment page for an order still waiting for payment, to
  /// pick another payment method. The view then shows the page and calls
  /// [finishPayment].
  Future<Result<PaymentCheckout>> changePaymentMethod(String orderId) async {
    isPlacingOrder = true;
    _notify();
    final result = await _payments!.changeMethod(user, orderId);
    isPlacingOrder = false;
    _notify();
    return result;
  }

  /// Checks an order's payment after the payment page was closed, or
  /// later from the history. Clears the cart once the payment is paid or
  /// waiting (e.g. a bank transfer to finish).
  Future<Result<OrderStatus>> finishPayment(
    String orderId, {
    bool fromCart = false,
  }) async {
    isPlacingOrder = true;
    _notify();
    final result = await _payments!.checkPayment(
      user,
      orderId,
      cancelIfNotStarted: fromCart,
    );
    if (fromCart && keepsOrder(result)) _cart.clear();
    if (await _orders.listOrders(user) case Ok(:final value)) orders = value;
    isPlacingOrder = false;
    _notify();
    return result;
  }

  /// True when the payment went through or is waiting to be finished
  /// (the order stays), false when cancelled or failed.
  static bool keepsOrder(Result<OrderStatus> result) => switch (result) {
    Ok(value: OrderStatus.pending || OrderStatus.awaitingPayment) => true,
    _ => false,
  };

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
