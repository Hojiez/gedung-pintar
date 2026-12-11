import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/delivery/delivery_rules.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/widgets/points_label.dart';
import '../view_models/services_view_model.dart';
import '../widgets/delivery_picker.dart';

/// Full-screen checkout: delivery choice, recipient details, the total and
/// the pay button. Pops true when the buyer confirms.
class OrderConfirmScreen extends StatelessWidget {
  const OrderConfirmScreen({
    super.key,
    required this.vm,
    required this.formKey,
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.floorCtrl,
    required this.load,
    required this.floors,
    required this.choice,
  });

  final ServicesViewModel vm;
  final DeliveryLoad load;

  /// The floors of the buyer's company; the delivery floor is one of them.
  final List<int> floors;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController floorCtrl;
  final ValueNotifier<DeliveryChoice?> choice;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.confirmOrderTitle)),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                vm.paysOnline
                    ? AppStrings.confirmOrderBodyOnline
                    : AppStrings.confirmOrderBody,
              ),
              const SizedBox(height: 16),
              DeliveryPicker(
                subtotal: vm.cartTotal,
                now: DateTime.now(),
                load: load,
                choice: choice,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama penerima'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Nama penerima wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'No. HP'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'No. HP wajib diisi.' : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: int.tryParse(floorCtrl.text) ?? floors.first,
                decoration: const InputDecoration(labelText: 'Lantai'),
                items: [
                  for (final floor in floors)
                    DropdownMenuItem(value: floor, child: Text('Lantai $floor')),
                ],
                onChanged: (floor) {
                  if (floor != null) floorCtrl.text = '$floor';
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: ValueListenableBuilder<DeliveryChoice?>(
                  valueListenable: choice,
                  builder: (context, picked, _) {
                    final fee = DeliveryRules.feeFor(
                      picked?.mode ?? DeliveryMode.regular,
                      vm.cartTotal,
                    );
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (fee > 0)
                          Text(
                            '${AppStrings.deliveryFeeLabel} '
                            '+${Formatters.rupiah(fee)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        Text(
                          Formatters.rupiah(vm.cartTotal + fee),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 20,
                          ),
                        ),
                        PointsLabel(points: vm.pointsToEarn, prefix: '+'),
                      ],
                    );
                  },
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(AppStrings.cancel),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  if (choice.value == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(AppStrings.deliveryPickFirst),
                      ),
                    );
                  } else if (formKey.currentState?.validate() ?? false) {
                    Navigator.of(context).pop(true);
                  }
                },
                child: const Text(AppStrings.confirm),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
