import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/domain/day_utils.dart';
import 'package:water_reminder_app/domain/streak.dart';

Set<String> days(List<DateTime> list) => list.map(dayKey).toSet();

void main() {
  group('dayKey / previousDay', () {
    test('formats with zero padding', () {
      expect(dayKey(DateTime(2026, 3, 5, 23, 59)), '2026-03-05');
    });

    test('crosses month and year boundaries', () {
      expect(dayKey(previousDay(DateTime(2026, 3, 1))), '2026-02-28');
      expect(dayKey(previousDay(DateTime(2026, 1, 1))), '2025-12-31');
    });

    test('walks back day by day across daylight-saving dates', () {
      // US clocks change on 8 Mar 2026, EU on 29 Mar 2026. Calendar
      // arithmetic must never skip or repeat a day.
      var d = DateTime(2026, 3, 10);
      final seen = <String>[];
      for (var i = 0; i < 4; i++) {
        seen.add(dayKey(d));
        d = previousDay(d);
      }
      expect(seen, ['2026-03-10', '2026-03-09', '2026-03-08', '2026-03-07']);

      d = DateTime(2026, 3, 30);
      seen.clear();
      for (var i = 0; i < 3; i++) {
        seen.add(dayKey(d));
        d = previousDay(d);
      }
      expect(seen, ['2026-03-30', '2026-03-29', '2026-03-28']);
    });
  });

  group('currentStreak', () {
    final today = DateTime(2026, 11, 9, 15, 30);

    test('no goal days -> 0', () {
      expect(currentStreak({}, today), 0);
    });

    test('only today met -> 1', () {
      expect(currentStreak(days([DateTime(2026, 11, 9)]), today), 1);
    });

    test('streak ending yesterday is alive while today is still open', () {
      final met = days([DateTime(2026, 11, 7), DateTime(2026, 11, 8)]);
      expect(currentStreak(met, today), 2);
    });

    test('three days ending today -> 3', () {
      final met = days([
        DateTime(2026, 11, 7),
        DateTime(2026, 11, 8),
        DateTime(2026, 11, 9),
      ]);
      expect(currentStreak(met, today), 3);
    });

    test('a missed day breaks the streak', () {
      // met today and 2 days ago, missed yesterday
      final met = days([DateTime(2026, 11, 7), DateTime(2026, 11, 9)]);
      expect(currentStreak(met, today), 1);
    });

    test('streak decays to 0 after a whole day is missed', () {
      // last met 2 days ago; yesterday missed; today not met
      final met = days([DateTime(2026, 11, 6), DateTime(2026, 11, 7)]);
      expect(currentStreak(met, today), 0);
    });

    test('counts across a month boundary', () {
      final met = days([
        DateTime(2026, 10, 30),
        DateTime(2026, 10, 31),
        DateTime(2026, 11, 1),
      ]);
      expect(currentStreak(met, DateTime(2026, 11, 2, 8)), 3);
    });

    test('time of day does not matter', () {
      final met = days([DateTime(2026, 11, 8), DateTime(2026, 11, 9)]);
      expect(currentStreak(met, DateTime(2026, 11, 9, 0, 1)), 2);
      expect(currentStreak(met, DateTime(2026, 11, 9, 23, 59)), 2);
    });
  });
}
