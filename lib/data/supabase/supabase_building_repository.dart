import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';
import '../repositories/building_repository.dart';
import 'supabase_support.dart';

class SupabaseBuildingRepository implements BuildingRepository {
  SupabaseBuildingRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Result<Building>> getMyBuilding(AppUser requester) => guard(
    () async => buildingFromRow(
      await _client
          .from('buildings')
          .select()
          .eq('id', requester.buildingId)
          .single(),
    ),
  );
}
