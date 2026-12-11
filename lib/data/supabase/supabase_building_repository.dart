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

  @override
  Future<Result<Building>> updateGeofence(
    AppUser requester, {
    required double latitude,
    required double longitude,
    required double radiusMeters,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      await _client.rpc(
        'admin_update_building_geofence',
        params: {
          'p_latitude': latitude,
          'p_longitude': longitude,
          'p_radius_meters': radiusMeters,
        },
      );
      return buildingFromRow(
        await _client
            .from('buildings')
            .select()
            .eq('id', requester.buildingId)
            .single(),
      );
    });
  }

  @override
  Future<Result<Building>> createBuilding(
    AppUser requester, {
    required String name,
    required int totalFloors,
    required double latitude,
    required double longitude,
    double radiusMeters = 100,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final id = await _client.rpc(
        'admin_create_building',
        params: {
          'p_name': name,
          'p_total_floors': totalFloors,
          'p_latitude': latitude,
          'p_longitude': longitude,
          'p_radius_meters': radiusMeters,
        },
      ) as String;
      // Not read back: the policy only lets you see your own building, so
      // the new tower is not visible to this account yet.
      return Building(
        id: id,
        name: name.trim(),
        totalFloors: totalFloors,
        geofence: GeoFence(
          latitude: latitude,
          longitude: longitude,
          radiusMeters: radiusMeters,
        ),
      );
    });
  }
}
