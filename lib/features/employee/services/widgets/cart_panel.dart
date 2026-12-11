import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/widgets/points_label.dart';
import '../view_models/services_view_model.dart';

/// Cart contents, total, points to earn and the "Bayar" button.
/// Shown on the right on wide screens, in a bottom sheet on phones.
class CartPanel extends StatelessWidget {
  const CartPanel({super.key, required this.onSubmit});

  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServicesViewModel>();
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.cart,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (vm.isCartEmpty)
          Text(AppStrings.cartEmpty, style: muted)
        else
          for (final line in vm.cartLines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text('${line.item.name} × ${line.quantity}')),
                  Text(
                    Formatters.rupiah(line.subtotal),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        const Divider(height: 28),
        Row(
          children: [
            const Expanded(child: Text(AppStrings.total)),
            Text(
              Formatters.rupiah(vm.cartTotal),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Expanded(child: Text(AppStrings.pointsToEarn)),
            PointsLabel(points: vm.pointsToEarn, prefix: '+'),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pengiriman terjadwal pukul 11.00 – 12.00 WIB (drop point per lantai).',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          vm.paysOnline ? AppStrings.paymentNoteOnline : AppStrings.paymentNote,
          style: theme.textTheme.bodySmall?.merge(muted),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: vm.canPlaceOrder ? onSubmit : null,
          child: vm.isPlacingOrder
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(AppStrings.placeOrder),
        ),
      ],
    );
  }
}
