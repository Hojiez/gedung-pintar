import '../../core/delivery/delivery_rules.dart';
import '../../core/loyalty/loyalty_rules.dart';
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
    DeliveryChoice? delivery,
  }) => createOrder(
    requester,
    quantities: quantities,
    paid: true,
    delivery: delivery,
  );

  /// Validates, prices and saves an order. With [paid] false it waits for
  /// an online payment ([OrderStatus.awaitingPayment]) and no points are
  /// added until [applyPayment] says it is paid.
  Future<Result<Order>> createOrder(
    AppUser requester, {
    required Map<String, int> quantities,
    required bool paid,
    DeliveryChoice? delivery,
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

    // Same rules as the database function (0011_delivery_capacity.sql).
    final subtotal = lines.fold(0, (sum, line) => sum + line.subtotal);
    final mode = delivery?.mode ?? DeliveryMode.regular;
    final slot = delivery?.slot;
    final load = _load(requester.buildingId);
    if (mode == DeliveryMode.regular && slot != null) {
      final ok =
          DeliveryRules.isWorkday(slot) &&
          slot.minute == 0 &&
          slot.hour >= DeliveryRules.firstHour &&
          slot.hour <= DeliveryRules.lastHour &&
          !slot.isBefore(_db.now().add(DeliveryRules.leadTime));
      if (!ok) {
        return const Result.err(
          ValidationFailure('Jadwal pengiriman tidak tersedia.'),
        );
      }
      if (load.slotFull(slot)) {
        return const Result.err(
          ValidationFailure('Jadwal ini sudah penuh. Pilih jam lain.'),
        );
      }
    }
    if (mode == DeliveryMode.instant && load.instantFull) {
      return const Result.err(
        ValidationFailure('Pengiriman Instan sedang penuh. Pilih Reguler.'),
      );
    }

    final account = _db.loyaltyAccounts[requester.id];
    if (account == null) {
      return const Result.err(NotFound('Akun poin tidak ditemukan.'));
    }

    // 2. Save the order and add the earned points together.
    // With Supabase this becomes one database function (RPC), run after
    // the payment is confirmed.
    final total = lines.fold(0, (sum, line) => sum + line.subtotal);
    final points = LoyaltyRules.pointsForPurchase(total);
    final now = _db.now();
    final order = Order(
      id: _db.nextId('order'),
      userId: requester.id,
      buildingId: requester.buildingId,
      items: List.unmodifiable(lines),
      status: paid ? OrderStatus.pending : OrderStatus.awaitingPayment,
      createdAt: now,
      pointsEarned: points,
      paymentUrl: paid ? null : 'https://example.test/pay/${requester.id}',
      deliveryMode: mode,
      deliverySlot: mode == DeliveryMode.regular ? slot : null,
      deliveryFee: DeliveryRules.feeFor(mode, subtotal),
    );
    _db.orders.add(order);
    if (paid) _addPoints(order);
    _db.markChanged('orders');
    return Result.ok(order);
  }

  /// Orders that still hold a place: paid, or waiting for payment inside
  /// the payment window.
  bool _holdsPlace(Order o) =>
      o.isPaid ||
      (o.status == OrderStatus.awaitingPayment &&
          o.createdAt.isAfter(_db.now().subtract(Order.paymentWindow)));

  DeliveryLoad _load(String buildingId) {
    final slots = <DateTime, int>{};
    var instant = 0;
    final hourAgo = _db.now().subtract(const Duration(hours: 1));
    for (final o in _db.orders) {
      if (o.buildingId != buildingId || !_holdsPlace(o)) continue;
      final slot = o.deliverySlot;
      if (o.deliveryMode == DeliveryMode.regular && slot != null) {
        slots.update(slot.toUtc(), (n) => n + 1, ifAbsent: () => 1);
      } else if (o.deliveryMode == DeliveryMode.instant &&
          o.createdAt.isAfter(hourAgo)) {
        instant++;
      }
    }
    return DeliveryLoad(slots: slots, instantActive: instant);
  }

  @override
  Future<Result<DeliveryLoad>> deliveryLoad(
    AppUser requester, {
    required DateTime from,
    required DateTime to,
  }) async => Result.ok(_load(requester.buildingId));

  /// What the payment provider says about an online order, like the
  /// apply_payment database function: 'paid' adds the points once.
  Order? byId(String orderId) {
    final i = _db.orders.indexWhere((o) => o.id == orderId);
    return i < 0 ? null : _db.orders[i];
  }

  Future<Result<OrderStatus>> applyPayment(
    String orderId, {
    required OrderStatus result,
  }) async {
    final i = _db.orders.indexWhere((o) => o.id == orderId);
    if (i < 0) return const Result.err(NotFound('Pesanan tidak ditemukan.'));
    final order = _db.orders[i];
    if (result == OrderStatus.pending &&
        (order.status == OrderStatus.awaitingPayment ||
            order.status == OrderStatus.cancelled)) {
      _db.orders[i] = order.copyWith(status: OrderStatus.pending);
      _addPoints(order);
    } else if (result == OrderStatus.cancelled &&
        order.status == OrderStatus.awaitingPayment) {
      _db.orders[i] = order.copyWith(status: OrderStatus.cancelled);
    }
    _db.markChanged('orders');
    return Result.ok(_db.orders[i].status);
  }

  void _addPoints(Order order) {
    final points = order.pointsEarned;
    final account = _db.loyaltyAccounts[order.userId];
    if (account == null) return;
    if (points <= 0) return;
    _db.loyaltyAccounts[order.userId] = account.copyWith(
      points: account.points + points,
    );
    _db.loyaltyTransactions.add(
      LoyaltyTransaction(
        userId: order.userId,
        amount: points,
        reason: 'Poin belanja ${order.id}',
        createdAt: _db.now(),
      ),
    );
    _db.markChanged('loyalty');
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
