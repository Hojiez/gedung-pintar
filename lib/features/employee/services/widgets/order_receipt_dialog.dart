import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/delivery/delivery_rules.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/widgets/points_label.dart';
import '../../../../models/order.dart';

/// Shopee-style order receipt shown after checkout.
Future<void> showOrderReceiptDialog(
  BuildContext context, {
  required Order order,
  required String recipientName,
  required String recipientPhone,
  required String deliveryFloor,
  bool isHistoryView = false,
}) {
  final schedule = switch (order.deliveryMode) {
    DeliveryMode.instant => AppStrings.deliveryInstantReceipt,
    DeliveryMode.regular when order.deliverySlot != null =>
      '${Formatters.slot(order.deliverySlot!)} WIB',
    _ => null,
  };
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(isHistoryView ? AppStrings.receiptTitle : 'Struk Pesanan'),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'No. Pesanan: ${order.id}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                Formatters.dateTime(order.createdAt),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              if (!isHistoryView ||
                  (recipientName.isNotEmpty && deliveryFloor.isNotEmpty) ||
                  schedule != null) ...[
                const Divider(height: 20),
                const Text(
                  'Alamat & Jadwal Pengiriman',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                if (recipientName.isNotEmpty) Text('$recipientName${recipientPhone.isNotEmpty ? ' · $recipientPhone' : ''}'),
                if (deliveryFloor.isNotEmpty) Text('Lantai $deliveryFloor (Drop Point)'),
                if (schedule != null) Text('Jadwal: $schedule'),
              ],
              const Divider(height: 20),
              const Text(
                'Rincian Produk',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              for (final item in order.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${item.name} × ${item.quantity}'),
                      ),
                      Text(Formatters.rupiah(item.subtotal)),
                    ],
                  ),
                ),
              if (order.deliveryFee > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      const Expanded(child: Text(AppStrings.deliveryFeeLabel)),
                      Text(Formatters.rupiah(order.deliveryFee)),
                    ],
                  ),
                ),
              const Divider(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      AppStrings.total,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    Formatters.rupiah(order.totalRupiah),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(child: Text(AppStrings.pointsToEarn)),
                  PointsLabel(points: order.pointsEarned, prefix: '+'),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    ),
  );
}
