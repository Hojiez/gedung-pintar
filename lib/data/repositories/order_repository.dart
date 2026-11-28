import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';

abstract interface class OrderRepository {
  /// Buys services with points.
  ///
  /// [quantities] maps a ServiceItem id to how many to buy.
  /// Checks the balance, deducts the points, records a loyalty transaction,
  /// and creates a pending order. If anything fails, nothing is changed.
  Future<Result<Order>> placeOrder(
    AppUser requester, {
    required Map<String, int> quantities,
  });

  /// Employees and HR see their own orders.
  /// The building admin sees all orders in their building. Newest first.
  Future<Result<List<Order>>> listOrders(AppUser requester);
}
