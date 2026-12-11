import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';

/// The deep-green left half of the login screen on wide screens.
class BrandPanel extends StatelessWidget {
  const BrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      color: palette.hero,
      padding: const EdgeInsets.all(48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppLogo(onDark: true, size: 40),
          const Spacer(),
          Text(
            AppStrings.tagline,
            style: textTheme.displaySmall?.copyWith(
              color: palette.onHero,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.brandDescription,
            style: textTheme.titleMedium?.copyWith(
              color: palette.onHero.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 32),
          const Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _FeatureChip(
                icon: Icons.fingerprint,
                label: AppStrings.featureAttendance,
              ),
              _FeatureChip(icon: Icons.stars, label: AppStrings.featurePoints),
              _FeatureChip(
                icon: Icons.storefront,
                label: AppStrings.featureServices,
              ),
            ],
          ),
          const Spacer(),
          Text(
            AppStrings.demoNotice,
            style: textTheme.bodySmall?.copyWith(
              color: palette.onHero.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final onHero = context.palette.onHero;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: onHero.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: onHero.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: onHero),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: onHero,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
