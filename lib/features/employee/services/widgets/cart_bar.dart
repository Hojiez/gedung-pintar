import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/theme/app_colors.dart';

/// Sticky bar at the bottom of the phone layout: item count, total, button.
class CartBar extends StatelessWidget {
  const CartBar({
    super.key,
    required this.count,
    required this.total,
    required this.onOpen,
  });

  final int count;
  final int total;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Marked as a button so screen readers announce it and can press it.
    return Semantics(
      button: true,
      label:
          '$count ${AppStrings.items}, '
          '${Formatters.rupiah(total)}. '
          '${AppStrings.viewCart}',
      onTap: onOpen,
      excludeSemantics: true,
      child: Material(
        color: palette.hero,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(Icons.shopping_bag_outlined, color: palette.onHero),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$count ${AppStrings.items} · ${Formatters.rupiah(total)}',
                    style: TextStyle(
                      color: palette.onHero,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  AppStrings.viewCart,
                  style: TextStyle(color: palette.onHero.withValues(alpha: 0.85)),
                ),
                Icon(Icons.chevron_right, color: palette.onHero),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
