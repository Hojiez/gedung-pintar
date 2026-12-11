import 'package:flutter/foundation.dart';

import '../../../core/loyalty/loyalty_rules.dart';
import '../../../core/result.dart';
import '../../../data/repositories/loyalty_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/loyalty_account.dart';

/// Building admin: view employee points and adjust them manually.
class AdminPointsViewModel extends ChangeNotifier {
  AdminPointsViewModel({
    required this.user,
    required this._loyalty,
  });

  final AppUser user;
  final LoyaltyRepository _loyalty;
  bool _disposed = false;

  bool isLoading = false;
  bool isSaving = false;
  AppFailure? loadError;
  List<EmployeePointSummary> employees = const [];
  String searchQuery = '';

  List<EmployeePointSummary> get filteredEmployees {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return employees;
    return [
      for (final e in employees)
        if (e.name.toLowerCase().contains(q) ||
            e.email.toLowerCase().contains(q) ||
            e.companyName.toLowerCase().contains(q) ||
            (e.employeeNumber?.toLowerCase().contains(q) ?? false))
          e,
    ];
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    _notify();
  }

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    _notify();
    switch (await _loyalty.listBuildingEmployeePoints(user)) {
      case Ok(:final value):
        employees = value;
      case Err(:final failure):
        loadError = failure;
    }
    isLoading = false;
    _notify();
  }

  Future<Result<int>> adjustPoints({
    required String employeeId,
    required PointAdjustmentMode mode,
    required int amount,
    required String reason,
  }) async {
    isSaving = true;
    _notify();
    final result = await _loyalty.adjustEmployeePoints(
      requester: user,
      employeeId: employeeId,
      mode: mode,
      amount: amount,
      reason: reason,
    );
    if (result case Ok(:final value)) {
      employees = [
        for (final e in employees)
          if (e.userId == employeeId) e.copyWith(points: value) else e,
      ];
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
