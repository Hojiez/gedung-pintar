import '../../core/loyalty/loyalty_rules.dart';
import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';

/// Points are personal: a user only ever sees their own, except the building
/// admin who can view and adjust employees' points in their building.
abstract interface class LoyaltyRepository {
  Future<Result<LoyaltyAccount>> getMyAccount(AppUser requester);

  /// Emits whenever points data changes, so screens can refresh.
  /// With Supabase this becomes a Realtime subscription.
  Stream<void> get changes;

  /// Newest first.
  Future<Result<List<LoyaltyTransaction>>> listMyTransactions(
    AppUser requester,
  );

  /// Building admin: all employees in the admin's building and their points.
  Future<Result<List<EmployeePointSummary>>> listBuildingEmployeePoints(
    AppUser requester,
  );

  /// Building admin: add, subtract, or set an employee's points with a reason.
  /// Returns the updated points balance.
  Future<Result<int>> adjustEmployeePoints({
    required AppUser requester,
    required String employeeId,
    required PointAdjustmentMode mode,
    required int amount,
    required String reason,
  });
}
