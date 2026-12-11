import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/role_labels.dart';
import '../../../core/platform/face_service.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/role_avatar.dart';
import '../../../models/app_user.dart';
import '../view_models/profile_view_model.dart';

/// Profile page for every role: who you are, where you work, edit profile,
/// change password, and log out.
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
    final session = context.watch<SessionController>();
    final theme = Theme.of(context);
    final user = session.currentUser ?? vm.user;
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
                        RoleAvatar(
                          role: user.role,
                          avatarUrl: user.avatarUrl,
                          size: 64,
                        ),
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
                        FilledButton.tonalIcon(
                          onPressed: () => _editProfile(context, user),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text(AppStrings.editProfile),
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
                        icon: Icons.email_outlined,
                        label: AppStrings.email,
                        value: user.email,
                      ),
                      if (user.employeeNumber case final number?)
                        _DetailTile(
                          icon: Icons.badge_outlined,
                          label: AppStrings.employeeNumber,
                          value: number,
                        ),
                      _DetailTile(
                        icon: Icons.phone_outlined,
                        label: AppStrings.phone,
                        value: (user.phone?.isNotEmpty ?? false)
                            ? user.phone!
                            : AppStrings.notSet,
                      ),
                      _DetailTile(
                        icon: Icons.verified_user_outlined,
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
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text(AppStrings.securitySection),
                    subtitle: const Text(AppStrings.changePasswordAction),
                    trailing: FilledButton.tonal(
                      onPressed: () => _changePassword(context),
                      child: const Text(AppStrings.changePasswordAction),
                    ),
                  ),
                ),
                if (context.read<FaceService>().supported) ...[
                  const SizedBox(height: 16),
                  _FaceDataCard(userId: user.id),
                ],
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: session.signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text(AppStrings.logout),
                ),
              ],
            ),
    );
  }
}

Future<void> _editProfile(BuildContext context, AppUser user) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(text: user.name);
  final phoneController = TextEditingController(text: user.phone ?? '');
  final avatarController = TextEditingController(text: user.avatarUrl ?? '');

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(AppStrings.editProfileTitle),
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: AppStrings.employeeName,
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return AppStrings.nameRequired;
                    if (t.length > 60) return 'Nama maksimal 60 karakter.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: AppStrings.phone,
                    hintText: AppStrings.phoneHint,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: avatarController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: AppStrings.avatarUrl,
                    hintText: AppStrings.avatarUrlHint,
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isNotEmpty &&
                        !t.startsWith('http://') &&
                        !t.startsWith('https://')) {
                      return AppStrings.invalidAvatarUrl;
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(true);
            }
          },
          child: const Text(AppStrings.save),
        ),
      ],
    ),
  );

  if (saved != true || !context.mounted) return;
  final result = await context.read<SessionController>().updateProfile(
    name: nameController.text,
    phone: phoneController.text,
    avatarUrl: avatarController.text,
  );
  if (!context.mounted) return;
  final message = switch (result) {
    Ok() => AppStrings.profileUpdated,
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> _changePassword(BuildContext context) async {
  final formKey = GlobalKey<FormState>();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(AppStrings.changePasswordTitle),
      content: SizedBox(
        width: 400,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.newPassword,
                ),
                validator: (v) =>
                    (v ?? '').length < 6 ? AppStrings.passwordTooShort : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.confirmNewPassword,
                ),
                validator: (v) => v != passwordController.text
                    ? AppStrings.passwordMismatch
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(true);
            }
          },
          child: const Text(AppStrings.saveNewPassword),
        ),
      ],
    ),
  );

  if (saved != true || !context.mounted) return;
  final result = await context.read<SessionController>().changePassword(
    passwordController.text,
  );
  if (!context.mounted) return;
  final message = switch (result) {
    Ok() => AppStrings.passwordChangedSuccess,
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
    // The value wraps inside the remaining width; as a ListTile trailing it
    // took all the space and squeezed the label to one letter per line.
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.secondary),
      title: Row(
        children: [
          Text(label),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows whether a face is registered on this phone, and lets the user
/// delete it.
class _FaceDataCard extends StatefulWidget {
  const _FaceDataCard({required this.userId});

  final String userId;

  @override
  State<_FaceDataCard> createState() => _FaceDataCardState();
}

class _FaceDataCardState extends State<_FaceDataCard> {
  late Future<bool> _enrolled = context.read<FaceService>().isEnrolled(
    widget.userId,
  );

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    await context.read<FaceService>().delete(widget.userId);
    if (!mounted) return;
    setState(() {
      _enrolled = Future.value(false);
    });
    messenger.showSnackBar(
      const SnackBar(content: Text(AppStrings.faceDataDeleted)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FutureBuilder<bool>(
        future: _enrolled,
        builder: (context, snapshot) {
          final enrolled = snapshot.data ?? false;
          return ListTile(
            leading: const Icon(Icons.face_outlined),
            title: const Text(AppStrings.faceDataTitle),
            subtitle: Text(
              enrolled ? AppStrings.faceDataSaved : AppStrings.faceDataNone,
            ),
            trailing: enrolled
                ? OutlinedButton(
                    onPressed: _delete,
                    child: const Text(AppStrings.faceDataDelete),
                  )
                : null,
          );
        },
      ),
    );
  }
}
