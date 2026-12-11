import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/points_label.dart';
import '../../../models/loyalty_account.dart';
import '../view_models/admin_points_view_model.dart';
import '../widgets/adjust_points_dialog.dart';

/// Building admin: manage employee points in the building.
class AdminPointsScreen extends StatelessWidget {
  const AdminPointsScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => AdminPointsViewModel(
      user: context.read<SessionController>().currentUser!,
      loyalty: context.read(),
    )..load(),
    child: const AdminPointsScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminPointsViewModel>();
    final theme = Theme.of(context);
    final items = vm.filteredEmployees;

    return PageScaffold(
      title: AppStrings.navPoints,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.adminPointsSubtitle,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: vm.setSearchQuery,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: AppStrings.searchEmployeeHint,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: items.isEmpty
                  ? const Align(
                      alignment: Alignment.topCenter,
                      child: EmptyState(
                        icon: Icons.stars_outlined,
                        message: AppStrings.noEmployees,
                      ),
                    )
                  : Card(
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) => _EmployeePointTile(
                          employee: items[i],
                          isSaving: vm.isSaving,
                          onAdjust: () => _adjust(context, items[i]),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmployeePointTile extends StatelessWidget {
  const _EmployeePointTile({
    required this.employee,
    required this.isSaving,
    required this.onAdjust,
  });

  final EmployeePointSummary employee;
  final bool isSaving;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      employee.companyName,
      ?employee.employeeNumber,
      employee.email,
    ].where((s) => s.isNotEmpty).join(' · ');

    return ListTile(
      title: Text(
        employee.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PointsLabel(points: employee.points),
          const SizedBox(width: 12),
          FilledButton.tonalIcon(
            onPressed: isSaving ? null : onAdjust,
            icon: const Icon(Icons.edit, size: 18),
            label: const Text(AppStrings.adjustPoints),
          ),
        ],
      ),
    );
  }
}

Future<void> _adjust(
  BuildContext context,
  EmployeePointSummary employee,
) async {
  final vm = context.read<AdminPointsViewModel>();
  final input = await showAdjustPointsDialog(context, employee: employee);
  if (input == null || !context.mounted) return;

  final result = await vm.adjustPoints(
    employeeId: employee.userId,
    mode: input.mode,
    amount: input.amount,
    reason: input.reason,
  );
  if (!context.mounted) return;

  final message = switch (result) {
    Ok() => AppStrings.pointsAdjusted,
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
