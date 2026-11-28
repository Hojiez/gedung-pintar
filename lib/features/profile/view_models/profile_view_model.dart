import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/building_repository.dart';
import '../../../data/repositories/company_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/building.dart';
import '../../../models/company.dart';

/// Loads the details shown on the profile page. Used by every role.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required this.user,
    required this._companies,
    required this._buildings,
  });

  final AppUser user;
  final CompanyRepository _companies;
  final BuildingRepository _buildings;
  bool _disposed = false;

  bool isLoading = false;
  Company? company;
  Building? building;

  Future<void> load() async {
    isLoading = true;
    _notify();
    if (await _buildings.getMyBuilding(user) case Ok(:final value)) {
      building = value;
    }
    if (user.companyId != null) {
      if (await _companies.getMyCompany(user) case Ok(:final value)) {
        company = value;
      }
    }
    isLoading = false;
    _notify();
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
