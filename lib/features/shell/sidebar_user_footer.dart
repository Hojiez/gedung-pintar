import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/role_labels.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/role_avatar.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RoleAvatar(role: user.role, size: 40, ringColor: AppColors.areia),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    user.role.label,
                    style: const TextStyle(
                      color: AppColors.areia,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text(AppStrings.logout),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.areia,
            side: BorderSide(color: AppColors.areia.withValues(alpha: 0.4)),
            minimumSize: const Size(0, 40),
          ),
        ),
      ],
    );
  }
}
