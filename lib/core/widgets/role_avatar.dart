import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../theme/app_colors.dart';

/// A round icon that shows a user's role at a glance.
class RoleAvatar extends StatelessWidget {
  const RoleAvatar({
    super.key,
    required this.role,
    this.size = 44,
    this.ringColor,
  });

  final UserRole role;
  final double size;

  /// Optional outline, so the avatar stays visible on a dark background.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (role) {
      UserRole.adminGedung => (Icons.apartment, AppColors.azul),
      UserRole.hr => (Icons.groups, AppColors.terra),
      UserRole.employee => (Icons.person, AppColors.verde),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: ringColor == null
            ? null
            : Border.all(color: ringColor!, width: 1.5),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.5),
    );
  }
}
