import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/platform/location_service_factory.dart';
import '../../../models/building.dart';
import '../view_models/buildings_view_model.dart';
import 'geofence_map.dart';

/// Add or edit a building: name, number of floors and the attendance
/// geofence. Pass [initial] to edit; otherwise [start] is where the map opens.
/// [copyCatalogFromName] (new building only) offers to copy that building's
/// services and rewards; it is on by default.
Future<BuildingFormValues?> showBuildingForm(
  BuildContext context, {
  Building? initial,
  GeoFence? start,
  String? copyCatalogFromName,
}) {
  final geo = initial?.geofence ?? start;
  final nameCtrl = TextEditingController(text: initial?.name ?? '');
  final floorsCtrl = TextEditingController(
    text: (initial?.totalFloors ?? 10).toString(),
  );
  final latCtrl = TextEditingController(
    text: (geo?.latitude ?? -6.2088).toString(),
  );
  final lngCtrl = TextEditingController(
    text: (geo?.longitude ?? 106.8456).toString(),
  );
  final radCtrl = TextEditingController(
    text: (geo?.radiusMeters ?? 100).round().toString(),
  );
  final formKey = GlobalKey<FormState>();
  String? locationError;
  var copyCatalog = copyCatalogFromName != null;

  return showDialog<BuildingFormValues>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(initial == null ? 'Tambah Gedung' : 'Edit Gedung'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama gedung'),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Nama gedung wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: floorsCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Jumlah lantai',
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      return n == null || n < 1 ? 'Minimal 1 lantai.' : null;
                    },
                  ),
                  if (copyCatalogFromName != null)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: copyCatalog,
                      onChanged: (v) =>
                          setState(() => copyCatalog = v ?? false),
                      title: Text(
                        'Salin layanan & hadiah dari $copyCatalogFromName',
                      ),
                      subtitle: const Text(
                        'Disalin sekali; setelah itu tiap gedung punya '
                        'katalog sendiri.',
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Lokasi & geofence absen',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          final pos = await createLocationService()
                              .getCurrentPosition();
                          if (pos == null) {
                            setState(
                              () => locationError =
                                  'Lokasi tidak bisa diambil. Izinkan lokasi '
                                  'di browser atau Windows, atau klik titiknya '
                                  'di peta.',
                            );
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
                        onPressed: () => setState(() {
                          latCtrl.text = '-6.175392';
                          lngCtrl.text = '106.827153';
                        }),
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
                      helperText:
                          'Radius besar (di atas 5000 m) membuat absen bisa '
                          'dilakukan dari jauh.',
                      helperMaxLines: 2,
                    ),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      return n == null || n <= 0 ? 'Radius harus > 0' : null;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop((
                  name: nameCtrl.text.trim(),
                  totalFloors: int.parse(floorsCtrl.text.trim()),
                  geofence: GeoFence(
                    latitude: double.parse(latCtrl.text.trim()),
                    longitude: double.parse(lngCtrl.text.trim()),
                    radiusMeters: double.parse(radCtrl.text.trim()),
                  ),
                  copyCatalog: copyCatalog,
                ));
              }
            },
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    ),
  );
}
