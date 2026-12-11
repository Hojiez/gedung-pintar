import 'package:material_ui/material_ui.dart';

import '../constants/service_labels.dart';
import '../../models/service_item.dart';

/// Small green label with the category icon and name.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category});

  final ServiceCategory category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.tertiary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: scheme.onTertiary),
          const SizedBox(width: 4),
          Text(
            category.label,
            style: TextStyle(
              color: scheme.onTertiary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
