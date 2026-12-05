import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/service_labels.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/points_label.dart';
import '../../../../models/order.dart';

/// One past order: date, items, total and status. An unpaid order gets a
/// "Cek pembayaran" button when [onCheckPayment] is given.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.onCheckPayment,
    this.isChecking = false,
  });

  final Order order;
  final VoidCallback? onCheckPayment;
  final bool isChecking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = order.items
        .map((l) => '${l.name} × ${l.quantity}')
        .join(', ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${order.id} · ${Formatters.dateTime(order.createdAt)}',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    items,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        Formatters.rupiah(order.totalRupiah),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (order.status != OrderStatus.cancelled) ...[
                        const SizedBox(width: 12),
                        PointsLabel(
                          points: order.pointsEarned,
                          prefix: '+',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                  if (onCheckPayment != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: isChecking ? null : onCheckPayment,
                      icon: isChecking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh, size: 18),
                      label: const Text(AppStrings.checkPayment),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            _StatusChip(status: order.status),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      OrderStatus.awaitingPayment => (AppColors.areia, AppColors.ink),
      OrderStatus.pending => (const Color(0xFFF1DED6), AppColors.terra),
      OrderStatus.done => (AppColors.verde, Colors.white),
      OrderStatus.cancelled => (const Color(0xFFE6E2DA), AppColors.ink),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
