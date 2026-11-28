import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';

/// Points are personal: a user only ever sees their own.
abstract interface class LoyaltyRepository {
  Future<Result<LoyaltyAccount>> getMyAccount(AppUser requester);

  /// Emits whenever points data changes, so screens can refresh.
  /// With Supabase this becomes a Realtime subscription.
  Stream<void> get changes;

  /// Newest first.
  Future<Result<List<LoyaltyTransaction>>> listMyTransactions(
    AppUser requester,
  );
}
