import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/delivery/delivery_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';
import '../repositories/order_repository.dart';
import 'supabase_support.dart';

class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository(this._client, this._changes);
  final SupabaseClient _client;
  final PointsChanges _changes;

  static const _select = '*, order_items(*)';

  /// The database function prices the order and adds the points.
  @override
  Future<Result<Order>> placeOrder(
    AppUser requester, {
    required Map<String, int> quantities,
    DeliveryChoice? delivery,
  }) async {
    if (quantities.isEmpty) {
      return const Result.err(ValidationFailure('Keranjang masih kosong.'));
    }
    final result = await guard(() async {
      final id = await _client.rpc(
        'place_order',
        params: {
          'p_items': [
            for (final MapEntry(key: id, value: quantity) in quantities.entries)
              {'service_id': id, 'quantity': quantity},
          ],
          if (delivery != null) 'p_delivery': delivery.toJson(),
        },
      );
      return orderFromRow(
        await _client.from('orders').select(_select).eq('id', id).single(),
      );
    });
    if (result is Ok) _changes.notify();
    return result;
  }

  @override
  Future<Result<DeliveryLoad>> deliveryLoad(
    AppUser requester, {
    required DateTime from,
    required DateTime to,
  }) => guard(() async {
    final data =
        await _client.rpc(
              'delivery_load',
              params: {
                'p_from': from.toUtc().toIso8601String(),
                'p_to': to.toUtc().toIso8601String(),
              },
            )
            as Map<String, dynamic>;
    final slots = (data['slots'] as Map?) ?? const {};
    return DeliveryLoad(
      slots: {
        for (final e in slots.entries)
          DateTime.parse(e.key as String).toUtc(): (e.value as num).toInt(),
      },
      instantActive: (data['instant'] as num?)?.toInt() ?? 0,
    );
  });

  /// Row Level Security decides: own orders, or the whole building for the
  /// building admin.
  @override
  Future<Result<List<Order>>> listOrders(AppUser requester) => guard(() async {
    final rows = await _client
        .from('orders')
        .select(_select)
        .eq('building_id', requester.buildingId)
        .order('created_at', ascending: false)
        .limit(100);
    return [for (final r in rows) orderFromRow(r)];
  });
}
