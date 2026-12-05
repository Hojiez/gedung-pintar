import 'package:supabase_flutter/supabase_flutter.dart';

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
        },
      );
      return orderFromRow(
        await _client.from('orders').select(_select).eq('id', id).single(),
      );
    });
    if (result is Ok) _changes.notify();
    return result;
  }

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
