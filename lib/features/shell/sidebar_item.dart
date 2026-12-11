import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';

/// One menu entry in the desktop sidebar.
class SidebarItem extends StatelessWidget {
  const SidebarItem({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Selected: amber with dark text; others: light text on the green.
    final color = selected ? palette.onAccent : palette.onHero.withValues(alpha: 0.85);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? palette.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          hoverColor: palette.onHero.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(selected ? item.selectedIcon : item.icon, color: color),
                const SizedBox(width: 14),
                Text(
                  item.label,
                  style: TextStyle(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
