import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/service_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/service_item.dart';

/// Building admin: services offered in their building (read-only for now).
class BuildingServicesViewModel extends ChangeNotifier {
  BuildingServicesViewModel({required this.user, required this._services});

  final AppUser user;
  final ServiceRepository _services;
  bool _disposed = false;

  bool isLoading = false;
  bool isSaving = false;
  AppFailure? loadError;
  List<ServiceItem> services = const [];

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    switch (await _services.listServicesInMyBuilding(user)) {
      case Ok(:final value):
        services = value;
      case Err(:final failure):
        loadError = failure;
    }
    isLoading = false;
    _notify();
  }

  Future<Result<ServiceItem>> createService({
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  }) async {
    isSaving = true;
    _notify();
    final result = await _services.createService(
      user,
      name: name,
      priceRupiah: priceRupiah,
      category: category,
    );
    if (result case Ok(:final value)) {
      services = [...services, value];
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
