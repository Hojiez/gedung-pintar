import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../models/app_user.dart';
import 'building_switcher.dart';
import 'sidebar_item.dart';
import 'sidebar_user_footer.dart';

/// The deep-green left menu shown on tablets and desktops.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.user,
    required this.onLogout,
  });

  static const width = 264.0;

  final List<NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final AppUser user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: width,
      color: palette.hero,
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: AppLogo(onDark: true),
          ),
          if (user.role == UserRole.adminGedung) ...[
            const SizedBox(height: 20),
            const BuildingSwitcher(),
            const SizedBox(height: 16),
          ] else
            const SizedBox(height: 36),
          for (var i = 0; i < items.length; i++) ...[
            SidebarItem(
              item: items[i],
              selected: i == selectedIndex,
              onTap: () => onSelect(i),
            ),
            const SizedBox(height: 4),
          ],
          const Spacer(),
          Divider(color: palette.onHero.withValues(alpha: 0.2)),
          const SizedBox(height: 12),
          SidebarUserFooter(user: user, onLogout: onLogout),
        ],
      ),
    );
  }
}
