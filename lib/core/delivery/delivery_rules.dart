/// How an order reaches the buyer.
enum DeliveryMode {
  /// Free, in a one hour slot the buyer picks (office hours).
  regular,

  /// Within an hour after payment, for a fee and a minimum purchase.
  instant,
}

/// What the buyer picked at checkout.
class DeliveryChoice {
  const DeliveryChoice.regular(DateTime this.slot) : mode = DeliveryMode.regular;
  const DeliveryChoice.instant() : mode = DeliveryMode.instant, slot = null;

  final DeliveryMode mode;

  /// Start of the one hour slot (regular only).
  final DateTime? slot;

  /// Sent to the database function, which re-checks every rule.
  Map<String, Object?> toJson() => {
    'mode': mode.name,
    if (slot != null) 'slot': slot!.toUtc().toIso8601String(),
  };
}

/// Delivery rules. Keep in sync with supabase/migrations/0011_delivery_capacity.sql.
///
/// shortcut: slots are built in the phone's local time and the database
/// checks them in WIB; fine while everyone is in Indonesia (WIB).
abstract final class DeliveryRules {
  /// Instant costs this much, and is free from [instantFreeFrom] of products.
  static const instantFee = 10000;
  static const instantFreeFrom = 50000;

  /// A regular slot holds this many orders; this many instant orders can be
  /// live at once.
  static const slotCapacity = 10;
  static const instantCapacity = 3;

  /// A slot must start at least this long from now (time to prepare).
  static const leadTime = Duration(minutes: 30);

  /// Slots start on the hour, 09.00 to 16.00 (the last ends at 17.00).
  static const firstHour = 9;
  static const lastHour = 16;

  /// How many working days ahead can be picked.
  static const daysAhead = 3;

  static int instantFeeFor(int subtotal) =>
      subtotal >= instantFreeFrom ? 0 : instantFee;

  static int feeFor(DeliveryMode mode, int subtotal) =>
      mode == DeliveryMode.instant ? instantFeeFor(subtotal) : 0;

  static bool isWorkday(DateTime day) => day.weekday <= DateTime.friday;

  /// Slots on [day] that start at least [leadTime] after [now].
  static List<DateTime> slotsOn(DateTime day, DateTime now) {
    if (!isWorkday(day)) return const [];
    return [
      for (var h = firstHour; h <= lastHour; h++)
        if (!DateTime(day.year, day.month, day.day, h)
            .isBefore(now.add(leadTime)))
          DateTime(day.year, day.month, day.day, h),
    ];
  }

  /// The next working days that still have a free slot.
  static List<DateTime> days(DateTime now) {
    final result = <DateTime>[];
    for (var i = 0; result.length < daysAhead && i < 14; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      if (slotsOn(day, now).isNotEmpty) result.add(day);
    }
    return result;
  }
}

/// How full the delivery slots are right now (from the database).
class DeliveryLoad {
  const DeliveryLoad({this.slots = const {}, this.instantActive = 0});

  /// Orders per slot start (UTC).
  final Map<DateTime, int> slots;

  /// Instant orders live right now.
  final int instantActive;

  bool slotFull(DateTime start) =>
      (slots[start.toUtc()] ?? 0) >= DeliveryRules.slotCapacity;

  bool get instantFull => instantActive >= DeliveryRules.instantCapacity;
}
