import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/result.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/page_scaffold.dart';
import '../../../../core/widgets/points_label.dart';
import '../../../../models/reward_item.dart';
import '../../../../models/reward_redemption.dart';
import '../view_models/rewards_view_model.dart';
import '../widgets/reward_card.dart';
import '../widgets/voucher_tile.dart';

/// Loyalty Shop: spend points on rewards, see your vouchers.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => RewardsViewModel(
      user: context.read<SessionController>().currentUser!,
      rewards: context.read(),
      loyalty: context.read(),
    )..load(),
    child: const RewardsScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RewardsViewModel>();
    return PageScaffold(
      title: AppStrings.shopTitle,
      maxWidth: 1200,
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(text: AppStrings.tabRewards),
                      Tab(text: AppStrings.tabMyVouchers),
                    ],
                  ),
                ),
                _BalanceChip(points: vm.balance),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: AsyncBody(
                isLoading: vm.isLoading,
                error: vm.loadError,
                onRetry: vm.load,
                builder: (context) =>
                    const TabBarView(children: [_RewardsTab(), _VouchersTab()]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceChip extends StatelessWidget {
  const _BalanceChip({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.accent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: PointsLabel(points: points, color: palette.onAccent),
    );
  }
}

Future<void> _redeem(BuildContext context, RewardItem reward) async {
  final vm = context.read<RewardsViewModel>();
  final confirmed = await showConfirmDialog(
    context,
    title: AppStrings.confirmRedeemTitle,
    confirmLabel: AppStrings.confirmRedeem,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(reward.name),
        const SizedBox(height: 8),
        PointsLabel(points: reward.costPoints),
      ],
    ),
  );
  if (!confirmed || !context.mounted) return;

  switch (await vm.redeem(reward)) {
    case Ok(:final value):
      if (context.mounted) await _showVoucher(context, value);
    case Err(:final failure):
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      }
  }
}

Future<void> _showVoucher(
  BuildContext context,
  RewardRedemption voucher, {
  String title = AppStrings.voucherTitle,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            voucher.rewardName,
            style: const TextStyle(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.dateTime(voucher.createdAt),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 16),
          SelectableText(
            voucher.voucherCode,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(AppStrings.voucherHint, textAlign: TextAlign.center),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
}

class _RewardsTab extends StatelessWidget {
  const _RewardsTab();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RewardsViewModel>();
    if (vm.rewards.isEmpty) {
      return const Align(
        alignment: Alignment.topCenter,
        child: EmptyState(icon: Icons.redeem, message: AppStrings.noRewards),
      );
    }
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 260,
        mainAxisExtent: 250,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: vm.rewards.length,
      itemBuilder: (context, i) {
        final reward = vm.rewards[i];
        return RewardCard(
          reward: reward,
          affordable: vm.canAfford(reward),
          shortfall: vm.shortfall(reward),
          isBusy: vm.redeemingId == reward.id,
          onRedeem: vm.redeemingId == null
              ? () => _redeem(context, reward)
              : null,
        );
      },
    );
  }
}

class _VouchersTab extends StatelessWidget {
  const _VouchersTab();

  @override
  Widget build(BuildContext context) {
    final vouchers = context.watch<RewardsViewModel>().vouchers;
    if (vouchers.isEmpty) {
      return const Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: Icons.confirmation_number_outlined,
          message: AppStrings.noVouchers,
        ),
      );
    }
    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: vouchers.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => VoucherTile(
          voucher: vouchers[i],
          onTap: () => _showVoucher(
            context,
            vouchers[i],
            title: AppStrings.voucherDetailTitle,
          ),
        ),
      ),
    );
  }
}
