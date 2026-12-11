import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/platform/file_service.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../models/app_user.dart';
import '../../../models/employee_draft.dart';
import '../csv/employee_csv.dart';
import '../view_models/employee_list_view_model.dart';
import '../widgets/add_employee_dialog.dart';
import '../widgets/credentials_dialog.dart';
import '../widgets/employee_tile.dart';
import '../widgets/import_dialogs.dart';

/// HR: employees of their own company. Add one with the form, or many
/// with the CSV template.
class EmployeeListScreen extends StatelessWidget {
  const EmployeeListScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => EmployeeListViewModel(
      user: context.read<SessionController>().currentUser!,
      employees: context.read(),
      companies: context.read(),
      attendance: context.read(),
    )..load(),
    child: const EmployeeListScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EmployeeListViewModel>();
    final theme = Theme.of(context);
    return PageScaffold(
      title: AppStrings.navEmployees,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              vm.company?.name ?? '',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${vm.employees.length} ${AppStrings.employeeCount}',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: vm.isSaving ? null : () => _addOne(context),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text(AppStrings.addEmployee),
                ),
                OutlinedButton.icon(
                  onPressed: () => _downloadTemplate(context),
                  icon: const Icon(Icons.download),
                  label: const Text(AppStrings.downloadTemplate),
                ),
                OutlinedButton.icon(
                  onPressed: vm.isSaving ? null : () => _importCsv(context),
                  icon: const Icon(Icons.upload_file),
                  label: const Text(AppStrings.uploadCsv),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: vm.employees.isEmpty
                  ? const Align(
                      alignment: Alignment.topCenter,
                      child: EmptyState(
                        icon: Icons.groups_outlined,
                        message: AppStrings.noEmployees,
                      ),
                    )
                  : Card(
                      child: ListView.separated(
                        itemCount: vm.employees.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final employee = vm.employees[i];
                          return EmployeeTile(
                            employee: employee,
                            isBusy: vm.isSaving,
                            onViewInitialPassword: () =>
                                _viewInitialPassword(context, employee),
                            onResetPassword: () =>
                                _requestReset(context, employee),
                            onResetAttendance: () =>
                                _resetAttendance(context, employee),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- actions (kept out of build() to keep the layout readable) ----

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

Future<void> _addOne(BuildContext context) async {
  final vm = context.read<EmployeeListViewModel>();
  final draft = await showAddEmployeeDialog(
    context,
    floors: vm.company?.floors ?? const [],
  );
  if (draft == null || !context.mounted) return;
  switch (await vm.addEmployee(draft)) {
    case Ok(:final value):
      if (context.mounted) await _showAccounts(context, [value]);
    case Err(:final failure):
      if (context.mounted) _snack(context, failure.message);
  }
}

Future<void> _downloadTemplate(BuildContext context) async {
  final files = context.read<FileService>();
  final result = await files.saveTextFile(
    'template_karyawan.csv',
    EmployeeCsv.template,
  );
  if (result case Err(:final failure) when context.mounted) {
    _snack(context, failure.message);
  }
}

Future<void> _importCsv(BuildContext context) async {
  final vm = context.read<EmployeeListViewModel>();
  final files = context.read<FileService>();

  final picked = await files.pickTextFile(extensions: ['csv']);
  if (!context.mounted) return;
  final PickedTextFile file;
  switch (picked) {
    case Ok(value: final value?):
      file = value;
    case Ok():
      return; // cancelled
    case Err(:final failure):
      _snack(context, failure.message);
      return;
  }

  final List<EmployeeDraft> drafts;
  switch (EmployeeCsv.parse(file.content)) {
    case Ok(:final value):
      drafts = value;
    case Err(:final failure):
      _snack(context, failure.message);
      return;
  }

  final confirmed = await confirmImport(
    context,
    fileName: file.name,
    drafts: drafts,
  );
  if (!confirmed || !context.mounted) return;

  switch (await vm.importEmployees(drafts)) {
    case Ok(:final value):
      if (context.mounted) await _showAccounts(context, value);
    case Err(failure: ImportFailure(:final errors)):
      if (context.mounted) await showImportErrors(context, errors);
    case Err(:final failure):
      if (context.mounted) _snack(context, failure.message);
  }
}

Future<void> _showAccounts(
  BuildContext context,
  List<NewEmployeeAccount> accounts,
) {
  return showCredentialsDialog(context, accounts: accounts);
}

Future<void> _viewInitialPassword(
  BuildContext context,
  AppUser employee,
) async {
  final vm = context.read<EmployeeListViewModel>();
  switch (await vm.getInitialPassword(employee.id)) {
    case Ok(:final value):
      if (!context.mounted) return;
      if (value == null) {
        _snack(context, AppStrings.passwordAlreadyChanged);
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(AppStrings.initialPasswordTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                employee.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(employee.email),
              const SizedBox(height: 12),
              const Text(AppStrings.initialPasswordHint),
              const SizedBox(height: 12),
              SelectableText(
                value,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (context.mounted) {
                  _snack(context, AppStrings.copied);
                }
              },
              icon: const Icon(Icons.copy, size: 18),
              label: const Text(AppStrings.copyPassword),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(AppStrings.close),
            ),
          ],
        ),
      );
    case Err(:final failure):
      if (context.mounted) _snack(context, failure.message);
  }
}

Future<void> _requestReset(BuildContext context, AppUser employee) async {
  final confirmed = await showConfirmDialog(
    context,
    title: AppStrings.resetPasswordConfirmTitle,
    content: Text(
      '${employee.name} (${employee.email})\n\n'
      '${AppStrings.resetPasswordConfirmBody}',
    ),
    confirmLabel: AppStrings.resetPassword,
  );
  if (!confirmed || !context.mounted) return;

  final vm = context.read<EmployeeListViewModel>();
  switch (await vm.requestPasswordReset(employee.id)) {
    case Ok():
      if (context.mounted) _snack(context, AppStrings.resetPasswordSent);
    case Err(:final failure):
      if (context.mounted) _snack(context, failure.message);
  }
}

Future<void> _resetAttendance(BuildContext context, AppUser employee) async {
  final confirmed = await showConfirmDialog(
    context,
    title: AppStrings.resetAttendanceConfirmTitle,
    content: Text(
      '${employee.name} (${employee.email})\n\n'
      '${AppStrings.resetAttendanceConfirmBody}',
    ),
    confirmLabel: AppStrings.resetAttendance,
  );
  if (!confirmed || !context.mounted) return;

  final vm = context.read<EmployeeListViewModel>();
  switch (await vm.resetAttendance(employee.id)) {
    case Ok():
      if (context.mounted) _snack(context, AppStrings.resetAttendanceSuccess);
    case Err(:final failure):
      if (context.mounted) _snack(context, failure.message);
  }
}
