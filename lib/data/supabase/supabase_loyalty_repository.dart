import '../../core/loyalty/loyalty_rules.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/loyalty_account.dart';
import '../../models/loyalty_transaction.dart';
import '../repositories/loyalty_repository.dart';
import 'supabase_support.dart';

/// Reads loyalty accounts and transactions; mutations happen via database RPCs.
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

  @override
  Future<Result<List<EmployeePointSummary>>> listBuildingEmployeePoints(
    AppUser requester,
  ) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final rows =
          await _client.rpc('list_building_employee_points') as List<dynamic>;
      return [
        for (final r in rows.cast<Row>())
          EmployeePointSummary(
            userId: r['user_id'] as String,
            name: r['name'] as String,
            email: r['email'] as String,
            employeeNumber: r['employee_number'] as String?,
            companyId: r['company_id'] as String?,
            companyName: (r['company_name'] as String?) ?? '',
            points: (r['points'] as num).toInt(),
          ),
      ];
    });
  }

  @override
  Future<Result<int>> adjustEmployeePoints({
    required AppUser requester,
    required String employeeId,
    required PointAdjustmentMode mode,
    required int amount,
    required String reason,
  }) async {
    if (requester.role != UserRole.adminGedung) {
      return const Result.err(PermissionDenied());
    }
    return guard(() async {
      final result = await _client.rpc(
        'admin_adjust_points',
        params: {
          'p_user_id': employeeId,
          'p_mode': mode.name,
          'p_amount': amount,
          'p_reason': reason,
        },
      );
      return (result as num).toInt();
    });
  }
}
