import 'package:material_ui/material_ui.dart';

import '../../../core/constants/role_labels.dart';
import '../../../core/widgets/role_avatar.dart';
import '../../../models/app_user.dart';

/// One employee in HR's list.
class EmployeeTile extends StatelessWidget {
  const EmployeeTile({super.key, required this.employee});

  final AppUser employee;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: RoleAvatar(role: employee.role, size: 40),
      title: Text(
        employee.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${employee.role.label} · ${employee.id}'),
    );
  }
}
