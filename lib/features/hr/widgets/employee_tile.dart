import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/role_avatar.dart';
import '../../../models/app_user.dart';

/// One employee in HR's list.
class EmployeeTile extends StatelessWidget {
  const EmployeeTile({
    super.key,
    required this.employee,
    required this.isBusy,
    required this.onViewInitialPassword,
    required this.onResetPassword,
    this.onResetAttendance,
  });

  final AppUser employee;
  final bool isBusy;
  final VoidCallback onViewInitialPassword;
  final VoidCallback onResetPassword;
  final VoidCallback? onResetAttendance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final infoLine = [
      employee.email,
      ?employee.employeeNumber,
      if (employee.floor != null) 'Lantai ${employee.floor}',
    ].join(' · ');
    final statusParts = <String>[
      if (employee.mustChangePassword)
        'Belum ganti password'
      else
        AppStrings.passwordAlreadyChanged,
      if (employee.passwordResetRequestedAt != null)
        AppStrings.resetPasswordRequestedBadge,
    ];

    return ListTile(
      leading: RoleAvatar(role: employee.role, size: 40),
      title: Text(
        employee.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(infoLine),
          Text(
            statusParts.join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: employee.passwordResetRequestedAt != null
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (employee.mustChangePassword)
            IconButton(
              tooltip: AppStrings.viewInitialPassword,
              onPressed: isBusy ? null : onViewInitialPassword,
              icon: const Icon(Icons.visibility_outlined),
            ),
          IconButton(
            tooltip: AppStrings.resetPassword,
            onPressed: isBusy ? null : onResetPassword,
            icon: const Icon(Icons.lock_reset_outlined),
          ),
          if (onResetAttendance != null)
            IconButton(
              tooltip: AppStrings.resetAttendance,
              onPressed: isBusy ? null : onResetAttendance,
              icon: const Icon(Icons.event_busy_outlined),
            ),
        ],
      ),
    );
  }
}
