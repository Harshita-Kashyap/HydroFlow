import 'day_utils.dart';

/// Number of consecutive calendar days, ending today or yesterday, on which
/// the daily goal was met.
///
/// [metDays] holds day keys ('yyyy-MM-dd') of days that met their goal.
/// Today may still be in progress, so a streak that ended yesterday is still
/// alive; it only drops to 0 once a whole day has been missed (BUG-02).
int currentStreak(Set<String> metDays, DateTime today) {
  var day = startOfDay(today);
  if (!metDays.contains(dayKey(day))) {
    day = previousDay(day);
  }

  var streak = 0;
  while (metDays.contains(dayKey(day))) {
    streak++;
    day = previousDay(day);
  }
  return streak;
}
