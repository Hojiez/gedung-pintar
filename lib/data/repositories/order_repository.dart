import '../../core/delivery/delivery_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';

abstract interface class OrderRepository {
  /// Buys services, paid in Rupiah (payment is simulated in Phase 1).
  ///
  /// [quantities] maps a ServiceItem id to how many to buy.
  /// Adds the earned loyalty points (see LoyaltyRules) and records them.
  /// [delivery] is the picked delivery slot or instant delivery (with its fee).
  Future<Result<Order>> placeOrder(
    AppUser requester, {
    required Map<String, int> quantities,
    DeliveryChoice? delivery,
  });

  /// How full the delivery slots are between [from] and [to], so full ones
  /// can be greyed out. Counts only; the database checks again on ordering.
  Future<Result<DeliveryLoad>> deliveryLoad(
    AppUser requester, {
    required DateTime from,
    required DateTime to,
  });

  /// Employees and HR see their own orders.
  /// The building admin sees all orders in their building. Newest first.
  Future<Result<List<Order>>> listOrders(AppUser requester);
}
