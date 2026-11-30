import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/reminders/reminder_planner.dart';

String hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

void main() {
  const cfg = ReminderPlanConfig(); // 08:00-22:00, every 90 min, 3 days
  const goal = 2000;

  List<DateTime> onDay(List<DateTime> all, int day) =>
      all.where((d) => d.day == day).toList();

  test('fresh morning: slots only inside the active window', () {
    final now = DateTime(2026, 11, 9, 7, 0);
    final plan = planReminders(
      now: now,
      config: cfg,
      goalMl: goal,
      consumedMl: 0,
    );

    expect(plan.length, 27); // 9 per day x 3 days
    expect(
      onDay(plan, 9).map(hm).toList(),
      ['09:30', '11:00', '12:30', '14:00', '15:30', '17:00', '18:30', '20:00', '21:30'],
    );
    for (final d in plan) {
      expect(d.hour >= 8 && d.hour < 22, isTrue, reason: 'no night reminders');
    }
  });

  test('result is ascending and always in the future', () {
    final now = DateTime(2026, 11, 9, 13, 0);
    final plan = planReminders(
      now: now,
      config: cfg,
      goalMl: goal,
      consumedMl: 0,
    );
    for (var i = 0; i < plan.length; i++) {
      expect(plan[i].isAfter(now), isTrue);
      if (i > 0) expect(plan[i].isAfter(plan[i - 1]), isTrue);
    }
    expect(onDay(plan, 9).map(hm).toList(),
        ['14:00', '15:30', '17:00', '18:30', '20:00', '21:30']);
  });

  test('goal already met: nothing today, tomorrow onwards as usual', () {
    final plan = planReminders(
      now: DateTime(2026, 11, 9, 13, 0),
      config: cfg,
      goalMl: goal,
      consumedMl: 2000,
    );
    expect(onDay(plan, 9), isEmpty);
    expect(plan.length, 18);
    expect(hm(plan.first), '09:30');
    expect(plan.first.day, 10);
  });

  test('ahead of pace: early reminders are skipped', () {
    final plan = planReminders(
      now: DateTime(2026, 11, 9, 7, 0),
      config: cfg,
      goalMl: goal,
      consumedMl: 1500,
    );
    expect(onDay(plan, 9).map(hm).toList(), ['20:00', '21:30']);
  });

  test('just drank: a reminder within the minimum gap is skipped', () {
    final plan = planReminders(
      now: DateTime(2026, 11, 9, 13, 55),
      config: cfg,
      goalMl: goal,
      consumedMl: 250,
      lastDrink: DateTime(2026, 11, 9, 13, 50),
    );
    expect(onDay(plan, 9).map(hm).toList().take(3).toList(),
        ['15:30', '17:00', '18:30']);
  });

  test('late evening: nothing left today', () {
    final plan = planReminders(
      now: DateTime(2026, 11, 9, 21, 45),
      config: cfg,
      goalMl: goal,
      consumedMl: 0,
    );
    expect(onDay(plan, 9), isEmpty);
    expect(plan.length, 18);
  });

  test('respects the maximum count', () {
    final plan = planReminders(
      now: DateTime(2026, 11, 9, 7, 0),
      config: const ReminderPlanConfig(maxReminders: 5),
      goalMl: goal,
      consumedMl: 0,
    );
    expect(plan.length, 5);
  });

  test('invalid settings produce no reminders', () {
    final now = DateTime(2026, 11, 9, 7, 0);
    List<DateTime> run(ReminderPlanConfig c) =>
        planReminders(now: now, config: c, goalMl: goal, consumedMl: 0);

    expect(run(const ReminderPlanConfig(wakeMinutes: 1320, sleepMinutes: 480)), isEmpty);
    expect(run(const ReminderPlanConfig(intervalMinutes: 5)), isEmpty);
    expect(run(const ReminderPlanConfig(daysAhead: 0)), isEmpty);
  });

  test('custom window and interval', () {
    final plan = planReminders(
      now: DateTime(2026, 11, 9, 5, 0),
      config: const ReminderPlanConfig(
        wakeMinutes: 6 * 60,
        sleepMinutes: 12 * 60,
        intervalMinutes: 120,
        daysAhead: 1,
      ),
      goalMl: goal,
      consumedMl: 0,
    );
    expect(plan.map(hm).toList(), ['08:00', '10:00']);
  });
}
