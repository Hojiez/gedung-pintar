import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/role_labels.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/role_avatar.dart';
import '../view_models/profile_view_model.dart';

/// Profile page for every role: who you are, where you work, log out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => ProfileViewModel(
      user: context.read<SessionController>().currentUser!,
      companies: context.read(),
      buildings: context.read(),
    )..load(),
    child: const ProfileScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final theme = Theme.of(context);
    final user = vm.user;
    final company = vm.company;

    return PageScaffold(
      title: AppStrings.navProfile,
      maxWidth: 720,
      child: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        RoleAvatar(role: user.role, size: 64),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.role.label,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      _DetailTile(
                        icon: Icons.badge_outlined,
                        label: AppStrings.role,
                        value: user.role.label,
                      ),
                      if (company != null) ...[
                        _DetailTile(
                          icon: Icons.business_outlined,
                          label: AppStrings.company,
                          value: company.name,
                        ),
                        _DetailTile(
                          icon: Icons.layers_outlined,
                          label: AppStrings.floors,
                          value: company.floors.join(', '),
                        ),
                      ],
                      if (vm.building case final building?)
                        _DetailTile(
                          icon: Icons.apartment_outlined,
                          label: AppStrings.building,
                          value: building.name,
                        ),
                      _DetailTile(
                        icon: Icons.tag,
                        label: AppStrings.accountId,
                        value: user.id,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: context.read<SessionController>().signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text(AppStrings.logout),
                ),
              ],
            ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.secondary),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}
