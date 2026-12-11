import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../data/repositories/building_repository.dart';
import '../../../models/building.dart';

/// Building admin: every building they manage, and which one is active.
class BuildingsViewModel extends ChangeNotifier {
  BuildingsViewModel({
    required this._session,
    required this._buildings,
  });

  final SessionController _session;
  final BuildingRepository _buildings;
  bool _disposed = false;

  bool isLoading = false;
  bool isSaving = false;
  AppFailure? loadError;
  List<Building> buildings = const [];

  String get activeId => _session.currentUser!.buildingId;

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    switch (await _buildings.listMyBuildings(_session.currentUser!)) {
      case Ok(:final value):
        buildings = value;
      case Err(:final failure):
        loadError = failure;
    }
    isLoading = false;
    _notify();
  }

  /// Adds a building and makes it the active one, so it shows up at once.
  Future<Result<Building>> create(BuildingFormValues v) async {
    isSaving = true;
    _notify();
    final created = await _buildings.createBuilding(
      _session.currentUser!,
      name: v.name,
      totalFloors: v.totalFloors,
      latitude: v.geofence.latitude,
      longitude: v.geofence.longitude,
      radiusMeters: v.geofence.radiusMeters,
      copyCatalogFrom: v.copyCatalog ? activeId : null,
    );
    if (created case Ok(:final value)) {
      final switched = await _session.switchBuilding(value.id);
      // The building exists even if the switch failed: list it anyway.
      await load();
      isSaving = false;
      _notify();
      if (switched is Err<void>) return Result.err(switched.failure);
      return created;
    }
    isSaving = false;
    _notify();
    return created;
  }

  Future<Result<Building>> update(String id, BuildingFormValues v) async {
    isSaving = true;
    _notify();
    final result = await _buildings.updateBuilding(
      _session.currentUser!,
      id: id,
      name: v.name,
      totalFloors: v.totalFloors,
      geofence: v.geofence,
    );
    if (result is Ok<Building>) {
      await load();
      // The sidebar shows the active building's name.
      _session.buildingsChanged();
    }
    isSaving = false;
    _notify();
    return result;
  }

  Future<Result<void>> switchTo(String id) async {
    isSaving = true;
    _notify();
    final result = await _session.switchBuilding(id);
    isSaving = false;
    _notify();
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Name, floors and location typed in the building form.
typedef BuildingFormValues = ({
  String name,
  int totalFloors,
  GeoFence geofence,
  bool copyCatalog,
});
