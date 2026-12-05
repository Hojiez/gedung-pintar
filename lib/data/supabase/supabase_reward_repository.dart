import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/result.dart';
import '../../models/app_user.dart';
import '../../models/reward_item.dart';
import '../../models/reward_redemption.dart';
import '../repositories/reward_repository.dart';
import 'supabase_support.dart';

class SupabaseRewardRepository implements RewardRepository {
  SupabaseRewardRepository(this._client, this._changes);
  final SupabaseClient _client;
  final PointsChanges _changes;

  @override
  Future<Result<List<RewardItem>>> listRewardsInMyBuilding(AppUser requester) =>
      guard(() async {
        final rows = await _client
            .from('rewards')
            .select()
            .eq('building_id', requester.buildingId)
            .order('cost_points');
        return [for (final r in rows) rewardFromRow(r)];
      });

  /// The database function checks the balance and issues the voucher.
  @override
  Future<Result<RewardRedemption>> redeem(
    AppUser requester, {
    required String rewardId,
  }) async {
    final result = await guard(() async {
      final id = await _client.rpc(
        'redeem_reward',
        params: {'p_reward_id': rewardId},
      );
      return redemptionFromRow(
        await _client.from('redemptions').select().eq('id', id).single(),
      );
    });
    if (result is Ok) _changes.notify();
    return result;
  }

  @override
  Future<Result<List<RewardRedemption>>> listMyRedemptions(AppUser requester) =>
      guard(() async {
        final rows = await _client
            .from('redemptions')
            .select()
            .eq('user_id', requester.id)
            .order('created_at', ascending: false);
        return [for (final r in rows) redemptionFromRow(r)];
      });
}
