import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';

/// What the add-company form returns when saved.
typedef CompanyFormValues = ({
  String name,
  List<int> floors,
  String hrName,
  String hrEmail,
});

/// Add a company (PT) with its first HR login. [floor] is the floor whose
/// "+" was tapped and starts selected; more floors can be picked.
Future<CompanyFormValues?> showAddCompanyDialog(
  BuildContext context, {
  required int totalFloors,
  int? floor,
}) {
  final nameCtrl = TextEditingController();
  final hrNameCtrl = TextEditingController();
  final hrEmailCtrl = TextEditingController();
  final selected = <int>{?floor};
  final formKey = GlobalKey<FormState>();
  var floorError = false;

  return showDialog<CompanyFormValues>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Tambah PT'),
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
                    decoration: const InputDecoration(
                      labelText: 'Nama perusahaan',
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Nama perusahaan wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  const Text('Lantai yang ditempati'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var f = 1; f <= totalFloors; f++)
                        FilterChip(
                          label: Text('$f'),
                          selected: selected.contains(f),
                          onSelected: (on) => setState(() {
                            on ? selected.add(f) : selected.remove(f);
                            floorError = false;
                          }),
                        ),
                    ],
                  ),
                  if (floorError)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Pilih minimal satu lantai.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Akun HR pertama',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'HR yang menambahkan karyawan. Password sementara dibuat '
                    'otomatis dan ditampilkan sekali.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: hrNameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama HR'),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Nama HR wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: hrEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email HR',
                      hintText: AppStrings.emailHint,
                    ),
                    validator: (v) =>
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(
                          (v ?? '').trim(),
                        )
                        ? null
                        : 'Format email tidak valid.',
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
              final formOk = formKey.currentState?.validate() ?? false;
              if (selected.isEmpty) setState(() => floorError = true);
              if (formOk && selected.isNotEmpty) {
                Navigator.of(context).pop((
                  name: nameCtrl.text.trim(),
                  floors: selected.toList()..sort(),
                  hrName: hrNameCtrl.text.trim(),
                  hrEmail: hrEmailCtrl.text.trim(),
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
