import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../repositories/loyalty_repository.dart';
import 'supabase_support.dart';

/// Read-only: points only change inside database functions.
class SupabaseLoyaltyRepository implements LoyaltyRepository {
  SupabaseLoyaltyRepository(this._client, this._changes);
  final SupabaseClient _client;
  final PointsChanges _changes;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<Result<LoyaltyAccount>> getMyAccount(AppUser requester) async {
    final result = await guard(
      () => _client
          .from('loyalty_accounts')
          .select()
          .eq('user_id', requester.id)
          .maybeSingle(),
    );
    return switch (result) {
      Ok(value: final row?) => Result.ok(
        LoyaltyAccount(
          userId: row['user_id'] as String,
          points: row['points'] as int,
        ),
      ),
      // The building admin has no points account.
      Ok(value: null) => const Result.err(
        NotFound('Akun poin tidak ditemukan.'),
      ),
      Err(:final failure) => Result.err(failure),
    };
  }

  @override
  Future<Result<List<LoyaltyTransaction>>> listMyTransactions(
    AppUser requester,
  ) => guard(() async {
    final rows = await _client
        .from('loyalty_transactions')
        .select()
        .eq('user_id', requester.id)
        .order('created_at', ascending: false)
        .limit(100);
    return [for (final r in rows) transactionFromRow(r)];
  });
}
