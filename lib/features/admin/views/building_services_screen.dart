import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/service_labels.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../models/service_item.dart';
import '../view_models/building_services_view_model.dart';
import '../widgets/admin_list_card.dart';
import '../widgets/service_form_dialog.dart';
import '../widgets/service_tile.dart';

/// Building admin: services/products offered in the building. Search and
/// filter by category, then tap a product to edit it.
class BuildingServicesScreen extends StatelessWidget {
  const BuildingServicesScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => BuildingServicesViewModel(
      user: context.read<SessionController>().currentUser!,
      services: context.read(),
    )..load(),
    child: const BuildingServicesScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BuildingServicesViewModel>();
    final shown = vm.visible;
    return PageScaffold(
      title: AppStrings.navServices,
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
                onPressed: vm.isSaving ? null : () => _addService(context, vm),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Produk / Layanan'),
              ),
            ),
            const SizedBox(height: 12),
            _SearchField(query: vm.query, onChanged: vm.setQuery),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text('Semua (${vm.services.length})'),
                  selected: vm.category == null,
                  onSelected: (_) => vm.setCategory(null),
                ),
                for (final c in ServiceCategory.values)
                  ChoiceChip(
                    avatar: Icon(c.icon, size: 16),
                    label: Text('${c.label} (${vm.countIn(c)})'),
                    selected: vm.category == c,
                    onSelected: (_) =>
                        vm.setCategory(vm.category == c ? null : c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: AdminListCard(
                subtitle: vm.isFiltering
                    ? '${shown.length} dari ${vm.services.length} '
                          '${AppStrings.serviceCount}'
                    : '${vm.services.length} ${AppStrings.serviceCount}',
                emptyState: vm.isFiltering
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const EmptyState(
                            icon: Icons.search_off,
                            message: 'Tidak ada produk yang cocok.',
                          ),
                          TextButton(
                            onPressed: vm.clearFilters,
                            child: const Text('Hapus filter'),
                          ),
                        ],
                      )
                    : const EmptyState(
                        icon: Icons.storefront_outlined,
                        message: AppStrings.noBuildingServices,
                      ),
                children: [
                  for (final s in shown)
                    ServiceTile(
                      service: s,
                      onEdit: vm.isSaving
                          ? null
                          : () => _editService(context, vm, s),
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

/// Search box whose text also clears when the view model's filters are reset.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.query, required this.onChanged});

  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final _ctrl = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(_SearchField old) {
    super.didUpdateWidget(old);
    if (widget.query != _ctrl.text) _ctrl.text = widget.query;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Cari produk atau layanan',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: widget.query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close),
                onPressed: () => widget.onChanged(''),
              ),
      ),
    );
  }
}

void _show(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> _addService(
  BuildContext context,
  BuildingServicesViewModel vm,
) async {
  final values = await showServiceForm(context);
  if (values == null || !context.mounted) return;
  final result = await vm.createService(
    name: values.name,
    priceRupiah: values.priceRupiah,
    category: values.category,
  );
  if (!context.mounted) return;
  _show(
    context,
    switch (result) {
      Ok(:final value) => '"${value.name}" berhasil ditambahkan.',
      Err(:final failure) => failure.message,
    },
  );
}

Future<void> _editService(
  BuildContext context,
  BuildingServicesViewModel vm,
  ServiceItem service,
) async {
  final values = await showServiceForm(context, initial: service);
  if (values == null || !context.mounted) return;
  final result = await vm.updateService(
    service.id,
    name: values.name,
    priceRupiah: values.priceRupiah,
    category: values.category,
  );
  if (!context.mounted) return;
  _show(
    context,
    switch (result) {
      Ok(:final value) => '"${value.name}" diperbarui.',
      Err(:final failure) => failure.message,
    },
  );
}
