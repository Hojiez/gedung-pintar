import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/service_labels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../models/service_item.dart';

/// Small olive label with the category icon and name.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category});

  final ServiceCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.verde,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            category.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
