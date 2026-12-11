import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/role_labels.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/role_avatar.dart';
import '../../core/widgets/theme_toggle_button.dart';
import '../../models/app_user.dart';

/// Bottom of the sidebar: who is logged in, and a logout button.
class SidebarUserFooter extends StatelessWidget {
  const SidebarUserFooter({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final AppUser user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final onHero = context.palette.onHero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RoleAvatar(role: user.role, size: 40, ringColor: onHero.withValues(alpha: 0.85)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: onHero,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    user.role.label,
                    style: TextStyle(
                      color: onHero.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            ThemeToggleButton(color: onHero),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text(AppStrings.logout),
          style: OutlinedButton.styleFrom(
            foregroundColor: onHero,
            side: BorderSide(color: onHero.withValues(alpha: 0.4)),
            minimumSize: const Size(0, 40),
          ),
        ),
      ],
    );
  }
}
