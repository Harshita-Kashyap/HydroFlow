/// Over-hydration guardrail (TRU-01).
///
/// Healthy kidneys can remove roughly 0.8-1 L of water per hour; drinking much
/// more than that in a short time can dilute blood sodium. The thresholds are
/// deliberately conservative and only produce a gentle notice, never a block.
const int kFastIntakeWindowMinutes = 60;
const int kFastIntakeLimitMl = 1000;

/// Warn when today's total would exceed this multiple of the goal.
const double kWellAboveGoalFactor = 1.5;

class DrinkEvent {
  const DrinkEvent(this.at, this.ml);

  final DateTime at;
  final int ml;
}

enum IntakeWarning { none, tooFastForAnHour, wellAboveGoal }

class IntakeCheck {
  const IntakeCheck(this.warning, [this.message]);

  final IntakeWarning warning;
  final String? message;

  bool get hasWarning => warning != IntakeWarning.none;
}

/// Checks what would happen if [pendingMl] were logged at [now].
///
/// [events] are the drinks already logged today (any order).
IntakeCheck checkIntake({
  required List<DrinkEvent> events,
  required DateTime now,
  required int pendingMl,
  required int goalMl,
}) {
  final windowStart = now.subtract(
    const Duration(minutes: kFastIntakeWindowMinutes),
  );

  var lastHour = pendingMl;
  var today = pendingMl;
  for (final e in events) {
    today += e.ml;
    if (e.at.isAfter(windowStart) && !e.at.isAfter(now)) {
      lastHour += e.ml;
    }
  }

  if (lastHour > kFastIntakeLimitMl) {
    return const IntakeCheck(
      IntakeWarning.tooFastForAnHour,
      'That is a lot of water in a short time. Pacing your drinks over the '
      'hour is easier on your body.',
    );
  }

  if (goalMl > 0 && today > goalMl * kWellAboveGoalFactor) {
    return const IntakeCheck(
      IntakeWarning.wellAboveGoal,
      'You are well above your goal for today. There is no need to drink more.',
    );
  }

  return const IntakeCheck(IntakeWarning.none);
}
