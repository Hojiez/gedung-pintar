import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/service_item.dart';
import '../repositories/service_repository.dart';
import 'supabase_support.dart';

class SupabaseServiceRepository implements ServiceRepository {
  SupabaseServiceRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Result<List<ServiceItem>>> listServicesInMyBuilding(
    AppUser requester,
  ) => guard(() async {
    final rows = await _client
        .from('services')
        .select()
        .eq('building_id', requester.buildingId)
        .order('category')
        .order('price_rupiah', ascending: false);
    return [for (final r in rows) serviceFromRow(r)];
  });

  @override
  Future<Result<ServiceItem>> createService(
    AppUser requester, {
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final id = await _client.rpc(
        'admin_create_service',
        params: {
          'p_name': name,
          'p_price_rupiah': priceRupiah,
          'p_category': category.name,
        },
      ) as String;
      return serviceFromRow(
        await _client.from('services').select().eq('id', id).single(),
      );
    });
  }

  @override
  Future<Result<ServiceItem>> updateService(
    AppUser requester, {
    required String id,
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      await _client.rpc(
        'admin_update_service',
        params: {
          'p_id': id,
          'p_name': name,
          'p_price_rupiah': priceRupiah,
          'p_category': category.name,
        },
      );
      return serviceFromRow(
        await _client.from('services').select().eq('id', id).single(),
      );
    });
  }
}
