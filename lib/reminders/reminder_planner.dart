/// Pace-aware reminder planning (REM-01, REM-02). Pure Dart: given the current
/// state it returns WHEN the next reminders should fire. The notification
/// service then schedules exactly those times (and cancels the rest) every time
/// the app opens, a drink is logged or settings change.
class ReminderPlanConfig {
  const ReminderPlanConfig({
    this.wakeMinutes = 8 * 60,
    this.sleepMinutes = 22 * 60,
    this.intervalMinutes = 90,
    this.minGapAfterDrinkMinutes = 30,
    this.daysAhead = 3,
    this.maxReminders = 40,
  });

  /// Active window as minutes after midnight. Overnight windows (sleep earlier
  /// than wake) are not supported yet.
  final int wakeMinutes;
  final int sleepMinutes;

  /// Gap between reminders inside the window (at least 15).
  final int intervalMinutes;

  /// Skip a reminder that would arrive this soon after a logged drink.
  final int minGapAfterDrinkMinutes;

  /// How many calendar days (including today) to plan.
  final int daysAhead;

  /// Hard cap on returned reminders (iOS keeps only 64 pending notifications).
  final int maxReminders;
}

/// Planned reminder times, ascending, all strictly after [now].
///
/// Today's reminders are skipped when the goal is already met, when the user
/// is ahead of an even pace through the active window, or when they drank
/// within [ReminderPlanConfig.minGapAfterDrinkMinutes] of the reminder.
/// Later days assume nothing has been drunk yet.
List<DateTime> planReminders({
  required DateTime now,
  required ReminderPlanConfig config,
  required int goalMl,
  required int consumedMl,
  DateTime? lastDrink,
}) {
  final wake = config.wakeMinutes;
  final sleep = config.sleepMinutes;
  final interval = config.intervalMinutes;

  if (interval < 15 || sleep <= wake || config.daysAhead < 1) return const [];

  final window = sleep - wake;
  final result = <DateTime>[];

  for (var d = 0; d < config.daysAhead; d++) {
    final isToday = d == 0;
    if (isToday && goalMl > 0 && consumedMl >= goalMl) continue;

    // First reminder one interval after waking up, last one before bedtime.
    for (var m = wake + interval; m < sleep; m += interval) {
      // Calendar arithmetic keeps slots correct across daylight-saving changes.
      final slot = DateTime(now.year, now.month, now.day + d, m ~/ 60, m % 60);
      if (!slot.isAfter(now)) continue;

      if (isToday) {
        final expectedByThen = goalMl * (m - wake) / window;
        if (consumedMl >= expectedByThen) continue; // ahead of pace

        if (lastDrink != null &&
            slot.difference(lastDrink).inMinutes <
                config.minGapAfterDrinkMinutes) {
          continue; // just drank
        }
      }

      result.add(slot);
      if (result.length >= config.maxReminders) return result;
    }
  }

  return result;
}
