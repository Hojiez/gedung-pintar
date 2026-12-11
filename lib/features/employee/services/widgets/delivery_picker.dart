import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/delivery/delivery_rules.dart';
import '../../../../core/format/formatters.dart';

/// Picks how the order is delivered: a free one hour slot in office hours
/// (regular), or instant for a fee when the purchase is big enough.
/// Writes the current choice to [choice] whenever it changes.
class DeliveryPicker extends StatefulWidget {
  const DeliveryPicker({
    super.key,
    required this.subtotal,
    required this.now,
    required this.load,
    required this.choice,
  });

  final int subtotal;
  final DateTime now;

  /// How full the slots are; full ones cannot be picked.
  final DeliveryLoad load;
  final ValueNotifier<DeliveryChoice?> choice;

  @override
  State<DeliveryPicker> createState() => _DeliveryPickerState();
}

class _DeliveryPickerState extends State<DeliveryPicker> {
  late final List<DateTime> _days = DeliveryRules.days(widget.now);
  DeliveryMode _mode = DeliveryMode.regular;
  late DateTime _day;
  DateTime? _slot;

  List<DateTime> get _slots => DeliveryRules.slotsOn(_day, widget.now);

  DateTime? _firstFree(DateTime day) => DeliveryRules.slotsOn(
    day,
    widget.now,
  ).where((s) => !widget.load.slotFull(s)).firstOrNull;

  @override
  void initState() {
    super.initState();
    // Start on the first day and hour that still has room, so checkout is
    // one tap.
    _day = _days.firstWhere((d) => _firstFree(d) != null, orElse: () => _days.first);
    _slot = _firstFree(_day);
    // Not while building: the total below listens to this value.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _publish();
    });
  }

  void _publish() {
    final slot = _slot;
    widget.choice.value = switch (_mode) {
      DeliveryMode.instant => const DeliveryChoice.instant(),
      DeliveryMode.regular => slot == null ? null : DeliveryChoice.regular(slot),
    };
  }

  void _set(VoidCallback change) {
    setState(change);
    _publish();
  }

  @override
  Widget build(BuildContext context) {
    final instantFee = DeliveryRules.instantFeeFor(widget.subtotal);
    final instantOk = !widget.load.instantFull;
    final missing = DeliveryRules.instantFreeFrom - widget.subtotal;
    final instantHint = !instantOk
        ? AppStrings.deliveryInstantFull
        : '${AppStrings.deliveryInstantHint} · '
              '${instantFee == 0 ? AppStrings.deliveryInstantFree : '+${Formatters.rupiah(instantFee)}'}'
              '${instantFee > 0 ? '\nBelanja ${Formatters.rupiah(missing)} lagi, Instan gratis' : ''}';
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.deliveryTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        // Same height for both cards, whichever has more text.
        IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _ModeCard(
                title: AppStrings.deliveryRegular,
                hint: AppStrings.deliveryRegularHint,
                selected: _mode == DeliveryMode.regular,
                onTap: () => _set(() => _mode = DeliveryMode.regular),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModeCard(
                title: AppStrings.deliveryInstant,
                hint: instantHint,
                selected: _mode == DeliveryMode.instant,
                onTap: instantOk
                    ? () => _set(() => _mode = DeliveryMode.instant)
                    : null,
              ),
            ),
          ],
        ),
        ),
        if (_mode == DeliveryMode.regular) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DropdownButtonFormField<DateTime>(
                  initialValue: _day,
                  decoration: const InputDecoration(
                    labelText: AppStrings.deliveryDay,
                  ),
                  items: [
                    for (final day in _days)
                      DropdownMenuItem(
                        value: day,
                        child: Text(Formatters.day(day)),
                      ),
                  ],
                  onChanged: (day) {
                    if (day == null) return;
                    _set(() {
                      _day = day;
                      _slot = _firstFree(day);
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<DateTime>(
                  // New key when the day changes, so the list restarts.
                  key: ValueKey(_day),
                  initialValue: _slot,
                  decoration: const InputDecoration(
                    labelText: AppStrings.deliveryHour,
                  ),
                  items: [
                    for (final slot in _slots)
                      DropdownMenuItem(
                        value: slot,
                        enabled: !widget.load.slotFull(slot),
                        child: Text(
                          widget.load.slotFull(slot)
                              ? '${Formatters.hourRange(slot)} · ${AppStrings.deliverySlotFull}'
                              : Formatters.hourRange(slot),
                          style: widget.load.slotFull(slot)
                              ? TextStyle(color: theme.disabledColor)
                              : null,
                        ),
                      ),
                  ],
                  onChanged: (slot) => _set(() => _slot = slot),
                ),
              ),
            ],
          ),
          if (_slot == null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                AppStrings.deliveryNoFreeSlot,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
              ),
            ),
        ],
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool selected;

  /// Null = not available: shown grey and cannot be tapped.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final muted = scheme.onSurface.withValues(alpha: 0.38);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: !enabled
                ? scheme.outlineVariant
                : selected
                ? scheme.secondary
                : scheme.outlineVariant,
            width: selected && enabled ? 1.5 : 1,
          ),
          color: !enabled
              ? scheme.onSurface.withValues(alpha: 0.06)
              : selected
              ? scheme.secondary.withValues(alpha: 0.08)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: enabled ? null : muted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              style: TextStyle(fontSize: 11, color: enabled ? null : muted),
            ),
          ],
        ),
      ),
    );
  }
}
