import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/points_label.dart';
import '../../../../models/reward_item.dart';

extension RewardCategoryIcon on RewardCategory {
  IconData get icon => switch (this) {
    RewardCategory.food => Icons.local_cafe_outlined,
    RewardCategory.parking => Icons.local_parking,
    RewardCategory.laundry => Icons.local_laundry_service_outlined,
    RewardCategory.merchandise => Icons.redeem,
  };
}

/// One reward in the Loyalty Shop.
class RewardCard extends StatelessWidget {
  const RewardCard({
    super.key,
    required this.reward,
    required this.affordable,
    required this.shortfall,
    required this.isBusy,
    required this.onRedeem,
  });

  final RewardItem reward;
  final bool affordable;
  final int shortfall;
  final bool isBusy;
  final VoidCallback? onRedeem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.secondaryContainer,
              foregroundColor: AppColors.terra,
              child: Icon(reward.category.icon),
            ),
            const SizedBox(height: 12),
            Text(
              reward.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              reward.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            PointsLabel(points: reward.costPoints),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: affordable && !isBusy ? onRedeem : null,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        affordable
                            ? AppStrings.redeem
                            : '${AppStrings.pointsShort} ${Formatters.points(shortfall)} ${AppStrings.pointsUnit}',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
