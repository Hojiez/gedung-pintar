import '../../core/loyalty/loyalty_rules.dart';
import '../../core/payment/payment_gateway.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_transaction.dart';
import '../../models/order.dart';
import '../repositories/order_repository.dart';
import 'mock_database.dart';

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._db);
  final MockDatabase _db;

  @override
  Future<Result<Order>> placeOrder(
    AppUser requester, {
    required Map<String, int> quantities,
  }) async {
    await _db.simulateLatency();

    // 1. Validate everything first, without changing any data.
    if (quantities.isEmpty) {
      return const Result.err(ValidationFailure('Keranjang masih kosong.'));
    }
    final lines = <OrderLine>[];
    for (final MapEntry(key: itemId, value: quantity) in quantities.entries) {
      if (quantity <= 0) {
        return const Result.err(
          ValidationFailure('Jumlah harus lebih dari 0.'),
        );
      }
      // Only services from the requester's own building can be bought.
      final item = _db.services
          .where((s) => s.id == itemId && s.buildingId == requester.buildingId)
          .firstOrNull;
      if (item == null) {
        return const Result.err(NotFound('Layanan tidak ditemukan.'));
      }
      lines.add(
        OrderLine(
          serviceItemId: item.id,
          name: item.name,
          priceRupiah: item.priceRupiah,
          quantity: quantity,
        ),
      );
    }

    if (_db.loyaltyAccounts[requester.id] == null) {
      return const Result.err(NotFound('Akun poin tidak ditemukan.'));
    }

    // 2. Save the order. Points are added once it is paid (recordPayment).
    final total = lines.fold(0, (sum, line) => sum + line.subtotal);
    final points = LoyaltyRules.pointsForPurchase(total);
    final now = _db.now();
    final order = Order(
      id: _db.nextId('order'),
      userId: requester.id,
      buildingId: requester.buildingId,
      items: List.unmodifiable(lines),
      status: OrderStatus.awaitingPayment,
      createdAt: now,
      pointsEarned: points,
    );
    _db
      ..orders.add(order)
      ..markChanged('orders');
    return Result.ok(order);
  }

  @override
  Future<Result<Order>> recordPayment(
    AppUser requester, {
    required String orderId,
    String? paymentRef,
    required PaymentState state,
  }) async {
    await _db.simulateLatency();
    final index = _db.orders.indexWhere(
      (o) => o.id == orderId && o.userId == requester.id,
    );
    if (index < 0) {
      return const Result.err(NotFound('Pesanan tidak ditemukan.'));
    }
    final order = _db.orders[index];
    // Already settled (paid or cancelled): nothing changes, no double points.
    if (order.status != OrderStatus.awaitingPayment) return Result.ok(order);

    final updated = order.copyWith(
      paymentRef: paymentRef,
      status: switch (state) {
        PaymentState.paid => OrderStatus.pending,
        PaymentState.pending => OrderStatus.awaitingPayment,
        PaymentState.failed || PaymentState.unpaid => OrderStatus.cancelled,
      },
    );
    _db.orders[index] = updated;

    final account = _db.loyaltyAccounts[requester.id];
    if (state == PaymentState.paid &&
        account != null &&
        order.pointsEarned > 0) {
      _db.loyaltyAccounts[requester.id] = account.copyWith(
        points: account.points + order.pointsEarned,
      );
      _db.loyaltyTransactions.add(
        LoyaltyTransaction(
          userId: requester.id,
          amount: order.pointsEarned,
          reason: 'Poin belanja ${order.id}',
          createdAt: _db.now(),
        ),
      );
      _db.markChanged('loyalty');
    }
    _db.markChanged('orders');
    return Result.ok(updated);
  }

  @override
  Future<Result<List<Order>>> listOrders(AppUser requester) async {
    await _db.simulateLatency();
    final isAdmin = requester.role == UserRole.adminGedung;
    final list =
        _db.orders
            .where(
              (o) =>
                  o.buildingId == requester.buildingId &&
                  (isAdmin || o.userId == requester.id),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Result.ok(List.unmodifiable(list));
  }
}
