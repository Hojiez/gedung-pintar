import 'package:flutter_test/flutter_test.dart';
import 'package:gedung_pintar/core/loyalty/streak.dart';
import 'package:gedung_pintar/data/mock/mock_attendance_repository.dart';
import 'package:gedung_pintar/data/mock/mock_database.dart';
import 'package:gedung_pintar/data/mock/mock_loyalty_repository.dart';
import 'package:gedung_pintar/data/mock/mock_seed.dart';

import '../helpers.dart';

/// Monday 2 Feb 2026 is the start of a week.
DateTime day(int offset, [int hour = 8]) => DateTime(2026, 2, 2 + offset, hour);

/// Mon–Fri of the week starting [weekOffset] weeks after 2 Feb 2026.
List<DateTime> fullWeek(int weekOffset) => [
  for (var d = 0; d < 5; d++) day(weekOffset * 7 + d),
];

void main() {
  group('computeStreak', () {
    test('no check-ins: streak 0', () {
      final s = computeStreak([], day(2));
      expect(s.weeksInRow, 0);
      expect(s.daysThisWeek, 0);
      expect(s.nextBonus, 20);
    });

    test('two complete weeks, this week in progress', () {
      final s = computeStreak(
        [...fullWeek(0), ...fullWeek(1), day(14), day(15)],
        day(16), // Wednesday of week 3
      );
      expect(s.weeksInRow, 2);
      expect(s.daysThisWeek, 2);
      expect(s.thisWeekComplete, isFalse);
      expect(s.nextBonus, 40);
    });

    test('a missed week resets the streak', () {
      final s = computeStreak(
        [...fullWeek(0), day(7), day(8)], // week 2 incomplete
        day(15),
      );
      expect(s.weeksInRow, 0);
    });

    test('weekend check-ins do not count', () {
      final s = computeStreak(
        [day(0), day(1), day(2), day(3), day(5), day(6)], // Mon–Thu + Sat, Sun
        day(6),
      );
      expect(s.daysThisWeek, 4);
      expect(s.thisWeekComplete, isFalse);
    });
  });

  group('check-in awards the streak bonus', () {
    late DateTime now;
    late MockDatabase db;
    late MockAttendanceRepository attendance;
    late MockLoyaltyRepository loyalty;

    setUp(() {
      now = day(0);
      db = seedDemoData(MockDatabase(clock: () => now));
      attendance = MockAttendanceRepository(db);
      loyalty = MockLoyaltyRepository(db);
    });

    Future<void> checkInOn(List<DateTime> days) async {
      final user = userById(db, 'user-emp-a1');
      for (final d in days) {
        now = d;
        unwrap(await attendance.checkIn(user));
      }
    }

    Future<int> points() async =>
        unwrap(await loyalty.getMyAccount(userById(db, 'user-emp-a1'))).points;

    test('week 1 gives +20 on the fifth workday only', () async {
      await checkInOn(fullWeek(0).take(4).toList());
      expect(await points(), 150);
      await checkInOn([fullWeek(0).last]);
      expect(await points(), 170);
    });

    test('weeks 1, 2, 3 give 20, 30, 40', () async {
      await checkInOn([...fullWeek(0), ...fullWeek(1), ...fullWeek(2)]);
      expect(await points(), 150 + 20 + 30 + 40);
      final streak = unwrap(
        await attendance.getMyStreak(userById(db, 'user-emp-a1')),
      );
      expect(streak.weeksInRow, 3);
    });

    test('after a missed week the bonus starts again at 20', () async {
      await checkInOn([...fullWeek(0), day(7), ...fullWeek(2)]);
      expect(await points(), 150 + 20 + 20);
    });
  });
}
