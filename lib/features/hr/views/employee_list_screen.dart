import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/employee_list_view_model.dart';
import '../widgets/add_employee_dialog.dart';
import '../widgets/employee_tile.dart';

/// HR: employees of their own company, and a button to add one.
class EmployeeListScreen extends StatelessWidget {
  const EmployeeListScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => EmployeeListViewModel(
      user: context.read<SessionController>().currentUser!,
      employees: context.read(),
      companies: context.read(),
    )..load(),
    child: const EmployeeListScreen(),
  );

  Future<void> _add(BuildContext context) async {
    final vm = context.read<EmployeeListViewModel>();
    final name = await showAddEmployeeDialog(context);
    if (name == null || !context.mounted) return;
    final result = await vm.addEmployee(name);
    if (!context.mounted) return;
    final message = switch (result) {
      Ok() => AppStrings.employeeAdded,
      Err(:final failure) => failure.message,
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vm.company?.name ?? '',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${vm.employees.length} ${AppStrings.employeeCount}',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: vm.isSaving ? null : () => _add(context),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text(AppStrings.addEmployee),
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
                        itemBuilder: (context, i) =>
                            EmployeeTile(employee: vm.employees[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
