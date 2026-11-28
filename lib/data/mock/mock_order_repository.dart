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
          pricePoints: item.pricePoints,
          quantity: quantity,
        ),
      );
    }

    final account = _db.loyaltyAccounts[requester.id];
    if (account == null) {
      return const Result.err(NotFound('Akun poin tidak ditemukan.'));
    }

    final total = lines.fold(0, (sum, line) => sum + line.subtotal);
    if (account.points < total) {
      return Result.err(
        InsufficientPoints(required: total, available: account.points),
      );
    }

    // 2. All checks passed: apply the changes together.
    // With Supabase this block becomes one database function (RPC), so the
    // deduction and the order are saved atomically on the server.
    final now = _db.now();
    final orderId = _db.nextId('order');
    _db.loyaltyAccounts[requester.id] = account.copyWith(
      points: account.points - total,
    );
    _db.loyaltyTransactions.add(
      LoyaltyTransaction(
        userId: requester.id,
        amount: -total,
        reason: 'Pesanan $orderId',
        createdAt: now,
      ),
    );
    final order = Order(
      id: orderId,
      userId: requester.id,
      buildingId: requester.buildingId,
      items: List.unmodifiable(lines),
      status: OrderStatus.pending,
      createdAt: now,
    );
    _db.orders.add(order);
    _db
      ..markChanged('loyalty')
      ..markChanged('orders');
    return Result.ok(order);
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
