import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/building_repository.dart';
import '../../../data/repositories/company_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/building.dart';
import '../../../models/company.dart';

/// Building admin: companies in the active building.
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

  /// Adds a company and its HR login, then reloads the list.
  Future<Result<NewCompany>> createCompany({
    required String name,
    required List<int> floors,
    required String hrName,
    required String hrEmail,
  }) async {
    isSaving = true;
    _notify();
    final result = await _companies.createCompany(
      user,
      name: name,
      floors: floors,
      hrName: hrName,
      hrEmail: hrEmail,
    );
    if (result is Ok<NewCompany>) {
      if (await _companies.listCompaniesInMyBuilding(user) case Ok(
        :final value,
      )) {
        companies = value;
      }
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
