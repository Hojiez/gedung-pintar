import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../theme/app_colors.dart';

/// A round icon (or profile photo) that shows a user's role at a glance.
class RoleAvatar extends StatelessWidget {
  const RoleAvatar({
    super.key,
    required this.role,
    this.size = 44,
    this.ringColor,
    this.avatarUrl,
  });

  final UserRole role;
  final double size;

  /// Optional outline, so the avatar stays visible on a dark background.
  final Color? ringColor;

  /// Optional network image URL; falls back to the role icon on error.
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final (icon, color, onColor) = switch (role) {
      UserRole.adminGedung => (Icons.apartment, scheme.primary, scheme.onPrimary),
      UserRole.hr => (Icons.groups, palette.accent, palette.onAccent),
      UserRole.employee => (Icons.person, scheme.tertiary, scheme.onTertiary),
    };
    final fallback = Icon(icon, color: onColor, size: size * 0.5);
    final url = avatarUrl?.trim() ?? '';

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
      child: url.isEmpty
          ? fallback
          : ClipOval(
              child: Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
    );
  }
}
