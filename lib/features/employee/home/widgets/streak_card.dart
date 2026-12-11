import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/loyalty/loyalty_rules.dart';
import '../../../../core/loyalty/streak.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/points_label.dart';

/// Weekly streak: weeks in a row, this week's progress and the next bonus.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.streak});

  final StreakStatus streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  color: context.palette.accentText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.streakTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 6,
              children: [
                Text(
                  '${streak.weeksInRow}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.palette.accentText,
                    height: 1,
                  ),
                ),
                Text(AppStrings.streakWeeks, style: muted),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (var day = 1; day <= LoyaltyRules.workdaysPerWeek; day++)
                  Expanded(
                    child: Container(
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: day <= streak.daysThisWeek
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${streak.daysThisWeek}/${LoyaltyRules.workdaysPerWeek} ${AppStrings.streakDaysThisWeek}',
              style: muted,
            ),
            const SizedBox(height: 12),
            if (streak.thisWeekComplete)
              Text(
                AppStrings.streakDone,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(AppStrings.streakNextBonus),
                  PointsLabel(points: streak.nextBonus, prefix: '+'),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
