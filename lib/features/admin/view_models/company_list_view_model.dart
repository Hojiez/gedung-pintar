import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/building_repository.dart';
import '../../../data/repositories/company_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/building.dart';
import '../../../models/company.dart';

/// Building admin: companies in their building.
class CompanyListViewModel extends ChangeNotifier {
  CompanyListViewModel({
    required this.user,
    required this._companies,
    required this._buildings,
  });

  final AppUser user;
  final CompanyRepository _companies;
  final BuildingRepository _buildings;
  bool _disposed = false;

  bool isLoading = false;
  bool isSaving = false;
  AppFailure? loadError;
  List<Company> companies = const [];
  Building? building;
  final List<Building> extraBuildings = [];

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    final (list, myBuilding) = await (
      _companies.listCompaniesInMyBuilding(user),
      _buildings.getMyBuilding(user),
    ).wait;
    switch (list) {
      case Ok(:final value):
        companies = value;
      case Err(:final failure):
        loadError = failure;
    }
    if (myBuilding case Ok(:final value)) building = value;
    isLoading = false;
    _notify();
  }

  Future<Result<Building>> updateGeofence({
    required double latitude,
    required double longitude,
    required double radiusMeters,
  }) async {
    isSaving = true;
    _notify();
    final result = await _buildings.updateGeofence(
      user,
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
    );
    if (result case Ok(:final value)) {
      building = value;
    }
    isSaving = false;
    _notify();
    return result;
  }

  Future<Result<Building>> createBuilding({
    required String name,
    required int totalFloors,
    required double latitude,
    required double longitude,
    double radiusMeters = 100,
  }) async {
    isSaving = true;
    _notify();
    final result = await _buildings.createBuilding(
      user,
      name: name,
      totalFloors: totalFloors,
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
    );
    if (result case Ok(:final value)) {
      extraBuildings.add(value);
    }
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
