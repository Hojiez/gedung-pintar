import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../data/repositories/service_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/service_item.dart';

/// Building admin: services offered in their building, with a search box and
/// a category filter (done here on the loaded list: a building has tens of
/// products, not thousands).
class BuildingServicesViewModel extends ChangeNotifier {
  BuildingServicesViewModel({required this.user, required this._services});

  final AppUser user;
  final ServiceRepository _services;
  bool _disposed = false;

  bool isLoading = false;
  bool isSaving = false;
  AppFailure? loadError;
  List<ServiceItem> services = const [];

  String query = '';
  ServiceCategory? category;

  /// [services] after the search text and the category filter.
  List<ServiceItem> get visible {
    final q = query.trim().toLowerCase();
    return [
      for (final s in services)
        if ((category == null || s.category == category) &&
            (q.isEmpty || s.name.toLowerCase().contains(q)))
          s,
    ];
  }

  bool get isFiltering => query.trim().isNotEmpty || category != null;

  /// How many products each category has, for the filter chips.
  int countIn(ServiceCategory c) =>
      services.where((s) => s.category == c).length;

  void setQuery(String value) {
    query = value;
    _notify();
  }

  void setCategory(ServiceCategory? value) {
    category = value;
    _notify();
  }

  void clearFilters() {
    query = '';
    category = null;
    _notify();
  }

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

  Future<Result<ServiceItem>> updateService(
    String id, {
    required String name,
    required int priceRupiah,
    required ServiceCategory category,
  }) async {
    isSaving = true;
    _notify();
    final result = await _services.updateService(
      user,
      id: id,
      name: name,
      priceRupiah: priceRupiah,
      category: category,
    );
    if (result case Ok(:final value)) {
      services = [for (final s in services) s.id == id ? value : s];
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
