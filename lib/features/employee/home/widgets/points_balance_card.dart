import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/points_label.dart';

/// The big points balance card (deep green).
class PointsBalanceCard extends StatelessWidget {
  const PointsBalanceCard({super.key, required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    return Card(
      color: palette.hero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              AppStrings.pointsBalance,
              style: textTheme.titleSmall?.copyWith(
                color: palette.onHero.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 8),
            PointsLabel(
              points: points,
              color: palette.onHero,
              style: textTheme.headlineMedium,
            ),
          ],
        ),
      ),
    );
  }
}
