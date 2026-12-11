import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../models/building.dart';
import '../view_models/buildings_view_model.dart';
import '../widgets/admin_list_card.dart';
import '../widgets/building_form_dialog.dart';

/// Building admin: all managed buildings. Add one, edit one, or make one the
/// active building (the one every other admin page shows).
class BuildingsScreen extends StatelessWidget {
  const BuildingsScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => BuildingsViewModel(
      session: context.read<SessionController>(),
      buildings: context.read(),
    )..load(),
    child: const BuildingsScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BuildingsViewModel>();
    return PageScaffold(
      title: AppStrings.navBuildings,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: vm.isSaving ? null : () => _add(context, vm),
                icon: const Icon(Icons.domain_add_outlined),
                label: const Text('Tambah Gedung'),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: AdminListCard(
                subtitle: '${vm.buildings.length} gedung dikelola',
                emptyState: const EmptyState(
                  icon: Icons.domain_outlined,
                  message: 'Belum ada gedung.',
                ),
                children: [
                  for (final b in vm.buildings)
                    _BuildingTile(
                      building: b,
                      active: b.id == vm.activeId,
                      busy: vm.isSaving,
                      onSwitch: () => _switch(context, vm, b),
                      onEdit: () => _edit(context, vm, b),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuildingTile extends StatelessWidget {
  const _BuildingTile({
    required this.building,
    required this.active,
    required this.busy,
    required this.onSwitch,
    required this.onEdit,
  });

  final Building building;
  final bool active;
  final bool busy;
  final VoidCallback onSwitch;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        child: const Icon(Icons.domain),
      ),
      title: Text(
        building.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${building.totalFloors} lantai · radius absen '
        '${building.geofence.radiusMeters.round()} m',
      ),
      trailing: Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (active)
            const Chip(label: Text('Aktif'))
          else
            OutlinedButton(
              onPressed: busy ? null : onSwitch,
              child: const Text('Pakai'),
            ),
          IconButton(
            tooltip: 'Edit gedung',
            onPressed: busy ? null : onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }
}

void _show(ScaffoldMessengerState messenger, String text) =>
    messenger.showSnackBar(SnackBar(content: Text(text)));

Future<void> _add(BuildContext context, BuildingsViewModel vm) async {
  // Taken first: switching to the new building rebuilds this page.
  final messenger = ScaffoldMessenger.of(context);
  final active = vm.buildings.where((b) => b.id == vm.activeId).firstOrNull;
  final values = await showBuildingForm(
    context,
    start: active?.geofence,
    copyCatalogFromName: active?.name,
  );
  if (values == null) return;
  final result = await vm.create(values);
  _show(
    messenger,
    switch (result) {
      Ok(:final value) =>
        'Gedung "${value.name}" ditambahkan dan sekarang aktif.',
      Err(:final failure) => failure.message,
    },
  );
}

Future<void> _edit(
  BuildContext context,
  BuildingsViewModel vm,
  Building building,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final values = await showBuildingForm(context, initial: building);
  if (values == null) return;
  final result = await vm.update(building.id, values);
  _show(
    messenger,
    switch (result) {
      Ok() => 'Gedung diperbarui.',
      Err(:final failure) => failure.message,
    },
  );
}

Future<void> _switch(
  BuildContext context,
  BuildingsViewModel vm,
  Building building,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await vm.switchTo(building.id);
  _show(
    messenger,
    switch (result) {
      Ok() => 'Sekarang mengelola ${building.name}.',
      Err(:final failure) => failure.message,
    },
  );
}
