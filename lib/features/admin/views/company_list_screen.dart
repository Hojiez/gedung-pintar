import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/platform/location_service_factory.dart';
import '../../../core/result.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/company_list_view_model.dart';
import '../widgets/admin_list_card.dart';
import '../widgets/company_tile.dart';
import '../widgets/geofence_map.dart';

/// Building admin: all companies in the building, tower setup, and geofencing.
class CompanyListScreen extends StatelessWidget {
  const CompanyListScreen({super.key});

  static Widget create() => ChangeNotifierProvider(
    create: (context) => CompanyListViewModel(
      user: context.read<SessionController>().currentUser!,
      companies: context.read(),
      buildings: context.read(),
    )..load(),
    child: const CompanyListScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CompanyListViewModel>();
    final building = vm.building;
    return PageScaffold(
      title: AppStrings.navCompanies,
      child: AsyncBody(
        isLoading: vm.isLoading,
        error: vm.loadError,
        onRetry: vm.load,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (building != null)
                  FilledButton.tonalIcon(
                    onPressed: vm.isSaving
                        ? null
                        : () => _editGeofence(context, vm),
                    icon: const Icon(Icons.my_location_outlined),
                    label: Text(
                      'Geofence (${building.geofence.radiusMeters.round()} m)',
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: vm.isSaving
                      ? null
                      : () => _addBuilding(context, vm),
                  icon: const Icon(Icons.domain_add_outlined),
                  label: const Text('Tambah Menara'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: AdminListCard(
                title: building == null
                    ? ''
                    : '${building.name} (${building.totalFloors} lantai)',
                subtitle: '${vm.companies.length} ${AppStrings.companyCount}',
                emptyState: const EmptyState(
                  icon: Icons.business_outlined,
                  message: AppStrings.noCompanies,
                ),
                children: [for (final c in vm.companies) CompanyTile(company: c)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _editGeofence(
  BuildContext context,
  CompanyListViewModel vm,
) async {
  final current = vm.building!.geofence;
  final latCtrl = TextEditingController(text: current.latitude.toString());
  final lngCtrl = TextEditingController(text: current.longitude.toString());
  final radCtrl = TextEditingController(
    text: current.radiusMeters.round().toString(),
  );
  final formKey = GlobalKey<FormState>();
  String? locationError;

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Atur Lokasi & Geofence Absen'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          final pos = await createLocationService()
                              .getCurrentPosition();
                          if (pos == null) {
                            setState(() => locationError =
                                'Lokasi tidak bisa diambil. Izinkan lokasi di '
                                'browser atau Windows, atau klik titiknya di peta.');
                            return;
                          }
                          setState(() {
                            locationError = null;
                            latCtrl.text = pos.latitude.toStringAsFixed(6);
                            lngCtrl.text = pos.longitude.toStringAsFixed(6);
                          });
                        },
                        icon: const Icon(Icons.gps_fixed, size: 18),
                        label: const Text('Lokasi Saya Sekarang'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            latCtrl.text = '-6.175392';
                            lngCtrl.text = '106.827153';
                          });
                        },
                        icon: const Icon(Icons.explore_off_outlined, size: 18),
                        label: const Text('Simulasi Jauh (Monas)'),
                      ),
                    ],
                  ),
                  if (locationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      locationError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  GeofenceMap(
                    latCtrl: latCtrl,
                    lngCtrl: lngCtrl,
                    radiusCtrl: radCtrl,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Klik peta untuk memindahkan titik absen.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: latCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Latitude'),
                    validator: (v) => double.tryParse((v ?? '').trim()) == null
                        ? 'Latitude tidak valid'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: lngCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Longitude'),
                    validator: (v) => double.tryParse((v ?? '').trim()) == null
                        ? 'Longitude tidak valid'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: radCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Radius (meter)',
                    ),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n <= 0) return 'Radius harus > 0';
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
    ),
  );

  if (saved != true || !context.mounted) return;
  final result = await vm.updateGeofence(
    latitude: double.parse(latCtrl.text.trim()),
    longitude: double.parse(lngCtrl.text.trim()),
    radiusMeters: double.parse(radCtrl.text.trim()),
  );
  if (!context.mounted) return;
  final msg = switch (result) {
    Ok() => 'Geofence berhasil diperbarui.',
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

Future<void> _addBuilding(
  BuildContext context,
  CompanyListViewModel vm,
) async {
  final nameCtrl = TextEditingController();
  final floorsCtrl = TextEditingController(text: '10');
  final formKey = GlobalKey<FormState>();

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Tambah Menara / Gedung'),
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
                  labelText: 'Nama menara / gedung',
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Nama menara wajib diisi.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: floorsCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Jumlah lantai'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 1) return 'Minimal 1 lantai.';
                  return null;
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
  );

  if (saved != true || !context.mounted) return;
  final geo = vm.building?.geofence;
  final result = await vm.createBuilding(
    name: nameCtrl.text,
    totalFloors: int.parse(floorsCtrl.text.trim()),
    latitude: geo?.latitude ?? -6.2088,
    longitude: geo?.longitude ?? 106.8456,
    radiusMeters: geo?.radiusMeters ?? 100,
  );
  if (!context.mounted) return;
  final msg = switch (result) {
    Ok(:final value) => 'Menara "${value.name}" berhasil ditambahkan.',
    Err(failure: NotFound()) => 
      'Tidak bisa menambah menara. Pastikan Anda adalah admin gedung.',
    Err(:final failure) => failure.message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
