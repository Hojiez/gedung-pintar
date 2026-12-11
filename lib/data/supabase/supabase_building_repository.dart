import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/building.dart';
import '../repositories/building_repository.dart';
import 'supabase_support.dart';

class SupabaseBuildingRepository implements BuildingRepository {
  SupabaseBuildingRepository(this._client);
  final SupabaseClient _client;

  Future<Building> _read(String id) async => buildingFromRow(
    await _client.from('buildings').select().eq('id', id).single(),
  );

  @override
  Future<Result<Building>> getMyBuilding(AppUser requester) =>
      guard(() => _read(requester.buildingId));

  @override
  Future<Result<List<Building>>> listMyBuildings(AppUser requester) {
    if (requester.role != UserRole.adminGedung) {
      return Future.value(const Result.err(PermissionDenied()));
    }
    return guard(() async {
      // The policy on buildings only returns the ones this admin manages.
      final rows = await _client.from('buildings').select().order('name');
      return rows.map(buildingFromRow).toList();
    });
  }

  @override
  Future<Result<void>> switchBuilding(
    AppUser requester,
    String buildingId,
  ) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      await _client.rpc(
        'admin_switch_building',
        params: {'p_building_id': buildingId},
      );
    });
  }

  @override
  Future<Result<Building>> updateBuilding(
    AppUser requester, {
    required String id,
    required String name,
    required int totalFloors,
    required GeoFence geofence,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      await _client.rpc(
        'admin_update_building',
        params: {
          'p_building_id': id,
          'p_name': name,
          'p_total_floors': totalFloors,
          'p_latitude': geofence.latitude,
          'p_longitude': geofence.longitude,
          'p_radius_meters': geofence.radiusMeters,
        },
      );
      return _read(id);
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
    String? copyCatalogFrom,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final id =
          await _client.rpc(
                'admin_create_building',
                params: {
                  'p_name': name,
                  'p_total_floors': totalFloors,
                  'p_latitude': latitude,
                  'p_longitude': longitude,
                  'p_radius_meters': radiusMeters,
                  'p_copy_from': copyCatalogFrom,
                },
              )
              as String;
      return _read(id);
    });
  }
}
