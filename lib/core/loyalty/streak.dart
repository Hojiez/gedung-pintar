import 'loyalty_rules.dart';

/// The user's weekly attendance streak right now.
class StreakStatus {
  const StreakStatus({
    required this.weeksInRow,
    required this.daysThisWeek,
    required this.thisWeekComplete,
  });

  /// Complete weeks in a row, including this week if it is complete.
  final int weeksInRow;

  /// Workdays (Mon–Fri) checked in this week, 0–5.
  final int daysThisWeek;
  final bool thisWeekComplete;

  /// Bonus for the next week that gets completed.
  int get nextBonus => LoyaltyRules.streakBonus(weeksInRow + 1);
}

/// Monday 00:00 of the week that contains [day].
DateTime weekStart(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday));

/// Works out the streak from all of a user's check-in times.
/// Weekend check-ins are allowed but do not count.
StreakStatus computeStreak(Iterable<DateTime> checkIns, DateTime now) {
  final workdaysByWeek = <DateTime, Set<int>>{};
  for (final time in checkIns) {
    if (time.weekday > DateTime.friday) continue;
    workdaysByWeek.putIfAbsent(weekStart(time), () => {}).add(time.weekday);
  }
  bool isComplete(DateTime week) =>
      (workdaysByWeek[week]?.length ?? 0) >= LoyaltyRules.workdaysPerWeek;

  final current = weekStart(now);
  final thisWeekComplete = isComplete(current);

  // Count back from this week (if complete) or last week.
  var week = thisWeekComplete
      ? current
      : DateTime(current.year, current.month, current.day - 7);
  var weeksInRow = 0;
  while (isComplete(week)) {
    weeksInRow++;
    week = DateTime(week.year, week.month, week.day - 7);
  }

  return StreakStatus(
    weeksInRow: weeksInRow,
    daysThisWeek: workdaysByWeek[current]?.length ?? 0,
    thisWeekComplete: thisWeekComplete,
  );
}
