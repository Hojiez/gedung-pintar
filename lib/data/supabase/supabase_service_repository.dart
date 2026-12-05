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
}
