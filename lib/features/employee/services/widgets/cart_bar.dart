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
    // Marked as a button so screen readers announce it and can press it.
    return Semantics(
      button: true,
      label:
          '$count ${AppStrings.items}, '
          '${Formatters.points(total)} ${AppStrings.pointsUnit}. '
          '${AppStrings.viewCart}',
      onTap: onOpen,
      excludeSemantics: true,
      child: Material(
        color: AppColors.azul,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.shopping_bag_outlined, color: AppColors.areia),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$count ${AppStrings.items} · ${Formatters.points(total)} ${AppStrings.pointsUnit}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Text(
                  AppStrings.viewCart,
                  style: TextStyle(color: AppColors.areia),
                ),
                const Icon(Icons.chevron_right, color: AppColors.areia),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
