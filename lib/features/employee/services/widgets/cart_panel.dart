import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/points_label.dart';
import '../view_models/services_view_model.dart';

/// Cart contents, total, balance and the "Pesan" button.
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
                    Formatters.points(line.subtotal),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
        const Divider(height: 28),
        _SummaryRow(
          label: AppStrings.total,
          value: PointsLabel(points: vm.cartTotal),
        ),
        const SizedBox(height: 6),
        _SummaryRow(
          label: AppStrings.balance,
          value: Text(
            '${Formatters.points(vm.balance)} ${AppStrings.pointsUnit}',
            style: muted,
          ),
        ),
        if (!vm.isCartEmpty) ...[
          const SizedBox(height: 6),
          _SummaryRow(
            label: AppStrings.balanceAfter,
            value: Text(
              '${Formatters.points(vm.balanceAfter)} ${AppStrings.pointsUnit}',
              style: muted,
            ),
          ),
        ],
        if (!vm.canAfford) ...[
          const SizedBox(height: 12),
          const ErrorView(message: AppStrings.notEnoughPoints),
        ],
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        value,
      ],
    );
  }
}
