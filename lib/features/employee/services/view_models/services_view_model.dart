import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../../../data/repositories/loyalty_repository.dart';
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

  int get subtotal => item.pricePoints * quantity;
}

/// State and actions for the Layanan page: catalog, cart and order history.
class ServicesViewModel extends ChangeNotifier {
  ServicesViewModel({
    required this.user,
    required this._services,
    required this._orders,
    required this._loyalty,
  });

  final AppUser user;
  final ServiceRepository _services;
  final OrderRepository _orders;
  final LoyaltyRepository _loyalty;
  bool _disposed = false;

  bool isLoading = false;
  AppFailure? loadError;

  List<ServiceItem> _catalog = const [];
  int balance = 0;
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
  bool get canAfford => cartTotal <= balance;
  int get balanceAfter => balance - cartTotal;
  bool get canPlaceOrder => !isCartEmpty && canAfford && !isPlacingOrder;

  // ---------- loading and ordering ----------

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    final (catalog, _) = await (
      _services.listServicesInMyBuilding(user),
      _refreshBalanceAndOrders(),
    ).wait;
    switch (catalog) {
      case Ok(:final value):
        _catalog = value;
      case Err(:final failure):
        loadError = failure;
    }
    isLoading = false;
    _notify();
  }

  /// Places the cart as one order. The view shows the result to the user.
  /// The repository checks the balance again, so the rule is enforced even
  /// if this screen's balance is out of date.
  Future<Result<Order>> placeOrder() async {
    isPlacingOrder = true;
    _notify();
    final result = await _orders.placeOrder(user, quantities: Map.of(_cart));
    if (result is Ok) _cart.clear();
    await _refreshBalanceAndOrders();
    isPlacingOrder = false;
    _notify();
    return result;
  }

  Future<void> _refreshBalanceAndOrders() async {
    final (account, history) = await (
      _loyalty.getMyAccount(user),
      _orders.listOrders(user),
    ).wait;
    if (account case Ok(:final value)) balance = value.points;
    if (history case Ok(:final value)) orders = value;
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
