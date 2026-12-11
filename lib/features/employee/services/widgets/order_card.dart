import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/service_labels.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/points_label.dart';
import '../../../../models/order.dart';

/// One past order: date, items, total and status.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.onContinuePayment,
    this.onCheckPayment,
    this.onChangeMethod,
    this.onExpired,
    this.onViewReceipt,
  });

  final Order order;

  /// Shown for an order waiting for online payment (mobile app).
  final VoidCallback? onContinuePayment;
  final VoidCallback? onCheckPayment;
  final VoidCallback? onChangeMethod;

  /// Called once when the payment deadline passes (or has already passed).
  final VoidCallback? onExpired;
  final VoidCallback? onViewReceipt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waiting = order.status == OrderStatus.awaitingPayment;
    final timeUp = waiting && !DateTime.now().isBefore(order.paymentDeadline);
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
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        Formatters.rupiah(order.totalRupiah),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (order.status != OrderStatus.cancelled) ...[
                        PointsLabel(
                          points: order.pointsEarned,
                          prefix: '+',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                  if (waiting && onExpired != null) ...[
                    const SizedBox(height: 6),
                    _PayCountdown(
                      deadline: order.paymentDeadline,
                      onExpired: onExpired!,
                    ),
                  ],
                  if (onContinuePayment != null || onCheckPayment != null || onViewReceipt != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (onContinuePayment != null && !timeUp)
                          FilledButton(
                            onPressed: onContinuePayment,
                            child: const Text(AppStrings.paymentContinue),
                          ),
                        if (onChangeMethod != null && !timeUp)
                          OutlinedButton(
                            onPressed: onChangeMethod,
                            child: const Text(AppStrings.paymentChangeMethod),
                          ),
                        if (onCheckPayment != null)
                          OutlinedButton(
                            onPressed: onCheckPayment,
                            child: const Text(AppStrings.paymentCheck),
                          ),
                        if (onViewReceipt != null)
                          OutlinedButton.icon(
                            onPressed: onViewReceipt,
                            icon: const Icon(Icons.receipt_long_outlined, size: 18),
                            label: const Text(AppStrings.viewReceipt),
                          ),
                      ],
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
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final (background, foreground) = switch (status) {
      OrderStatus.awaitingPayment => (palette.warnBg, palette.warn),
      OrderStatus.pending => (palette.pill, palette.onPill),
      OrderStatus.done => (scheme.tertiary, scheme.onTertiary),
      OrderStatus.cancelled => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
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

/// "Bayar dalam 08:42", ticking every second. Calls [onExpired] once when
/// it reaches zero; an order opened already past the deadline calls it at
/// once, so the server can cancel it.
class _PayCountdown extends StatefulWidget {
  const _PayCountdown({required this.deadline, required this.onExpired});

  final DateTime deadline;
  final VoidCallback onExpired;

  @override
  State<_PayCountdown> createState() => _PayCountdownState();
}

class _PayCountdownState extends State<_PayCountdown> {
  Timer? _timer;
  bool _fired = false;

  Duration get _left => widget.deadline.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (_left <= Duration.zero && !_fired) {
      _fired = true;
      _timer?.cancel();
      widget.onExpired();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _left;
    final text = left <= Duration.zero
        ? AppStrings.paymentTimeUp
        : '${AppStrings.paymentTimeLeft} '
              '${left.inMinutes.toString().padLeft(2, '0')}:'
              '${(left.inSeconds % 60).toString().padLeft(2, '0')}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.timer_outlined, size: 16, color: context.palette.warn),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: context.palette.warn,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
