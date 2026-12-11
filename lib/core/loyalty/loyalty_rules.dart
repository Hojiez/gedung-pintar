import 'dart:math';

/// How a building admin can adjust an employee's points.
enum PointAdjustmentMode { add, subtract, set }

/// All point rules in one place, so they are easy to explain and change.
///
/// Earning:
///   - Buying services: 1 point per Rp10.000 spent.
///   - Weekly streak: check in on all 5 workdays (Mon–Fri) of a week.
///     Week 1 = 20, week 2 = 30, week 3 = 40, then 50 per week.
///     Missing a week resets the streak.
/// Spending: Loyalty Shop rewards (prices are set in the mock seed data).
abstract final class LoyaltyRules {
  static const rupiahPerPoint = 10000;
  static const workdaysPerWeek = 5;
  static const streakBaseBonus = 20;
  static const streakStepBonus = 10;
  static const streakMaxBonus = 50;
  static const welcomeBonus = 150;

  static const otherReasonLabel = 'Lainnya';

  /// Default preset reasons for manual admin point adjustments.
  static const adjustmentReasonPresets = [
    'Bonus Event / Promo Gedung',
    'Apresiasi Kinerja / Partisipasi',
    'Kompensasi Kendala Layanan',
    'Koreksi Sistem / Selisih Poin',
    'Hadiah Aktivitas / Tantangan',
    'Penyesuaian Pelanggaran',
    otherReasonLabel,
  ];

  /// Points for a purchase of [rupiah].
  static int pointsForPurchase(int rupiah) => rupiah ~/ rupiahPerPoint;

  /// Bonus for completing week number [weekNumber] of a streak (1-based).
  static int streakBonus(int weekNumber) =>
      min(streakBaseBonus + streakStepBonus * (weekNumber - 1), streakMaxBonus);
}
