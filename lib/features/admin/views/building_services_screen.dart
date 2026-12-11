import 'package:flutter/services.dart';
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
import '../widgets/service_tile.dart';

/// Building admin: services/products offered in the building.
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
            Expanded(
              child: AdminListCard(
                subtitle: '${vm.services.length} ${AppStrings.serviceCount}',
                emptyState: const EmptyState(
                  icon: Icons.storefront_outlined,
                  message: AppStrings.noBuildingServices,
                ),
                children: [
                  for (final s in vm.services) ServiceTile(service: s),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _addService(
  BuildContext context,
  BuildingServicesViewModel vm,
) async {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  var category = ServiceCategory.market;

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Tambah Produk / Layanan'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama produk / layanan',
                    hintText: 'Contoh: Aqua Galon 19L',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Nama produk wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Harga (Rp)',
                    prefixText: 'Rp ',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n < 0) return 'Harga tidak valid.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ServiceCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    for (final c in ServiceCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => category = v);
                  },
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
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    ),
  );

  if (saved != true || !context.mounted) return;
  final result = await vm.createService(
    name: nameCtrl.text,
    priceRupiah: int.parse(priceCtrl.text.trim()),
    category: category,
  );
  if (!context.mounted) return;
  final msg = switch (result) {
    Ok(:final value) => '"${value.name}" berhasil ditambahkan.',
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
