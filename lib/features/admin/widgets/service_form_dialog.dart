import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/service_labels.dart';
import '../../../models/service_item.dart';

/// What the product form returns when saved.
typedef ServiceFormValues = ({
  String name,
  int priceRupiah,
  ServiceCategory category,
});

/// Add a product/service, or edit [initial].
Future<ServiceFormValues?> showServiceForm(
  BuildContext context, {
  ServiceItem? initial,
}) {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController(text: initial?.name ?? '');
  final priceCtrl = TextEditingController(
    text: initial == null ? '' : '${initial.priceRupiah}',
  );
  var category = initial?.category ?? ServiceCategory.market;

  return showDialog<ServiceFormValues>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(
          initial == null ? 'Tambah Produk / Layanan' : 'Edit Produk / Layanan',
        ),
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
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop((
                  name: nameCtrl.text.trim(),
                  priceRupiah: int.parse(priceCtrl.text.trim()),
                  category: category,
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
