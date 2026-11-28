import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';

/// "Tambah" button, which becomes [−] n [+] once the quantity is above 0.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    if (quantity == 0) {
      return FilledButton.tonalIcon(
        onPressed: onIncrement,
        icon: const Icon(Icons.add, size: 18),
        label: const Text(AppStrings.add),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: 'Kurangi',
          onPressed: onDecrement,
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
        IconButton.filled(
          tooltip: 'Tambah',
          onPressed: onIncrement,
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}
