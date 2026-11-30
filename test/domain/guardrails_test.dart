import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/domain/guardrails.dart';

void main() {
  final now = DateTime(2026, 11, 9, 15, 0);

  DrinkEvent ago(int minutes, int ml) =>
      DrinkEvent(now.subtract(Duration(minutes: minutes)), ml);

  test('a normal drink raises no warning', () {
    final r = checkIntake(
      events: [ago(120, 250)],
      now: now,
      pendingMl: 250,
      goalMl: 2000,
    );
    expect(r.hasWarning, isFalse);
    expect(r.message, isNull);
  });

  test('more than 1 L within an hour warns', () {
    final r = checkIntake(
      events: [ago(50, 500), ago(30, 250), ago(10, 250)],
      now: now,
      pendingMl: 250, // 1250 ml inside the hour
      goalMl: 2000,
    );
    expect(r.warning, IntakeWarning.tooFastForAnHour);
    expect(r.message, isNotNull);
  });

  test('exactly 1 L within an hour does not warn', () {
    final r = checkIntake(
      events: [ago(30, 500), ago(10, 250)],
      now: now,
      pendingMl: 250, // exactly 1000 ml
      goalMl: 3000,
    );
    expect(r.hasWarning, isFalse);
  });

  test('drinks older than an hour are not counted as fast intake', () {
    final r = checkIntake(
      events: [ago(61, 800), ago(90, 800)],
      now: now,
      pendingMl: 250,
      goalMl: 3000,
    );
    expect(r.warning, isNot(IntakeWarning.tooFastForAnHour));
  });

  test('well above the daily goal warns gently', () {
    final r = checkIntake(
      events: [ago(180, 1500), ago(120, 1000)],
      now: now,
      pendingMl: 750, // 3250 ml > 1.5 x 2000
      goalMl: 2000,
    );
    expect(r.warning, IntakeWarning.wellAboveGoal);
  });

  test('fast intake takes priority over the daily-total warning', () {
    final r = checkIntake(
      events: [ago(20, 1500)],
      now: now,
      pendingMl: 500,
      goalMl: 1500,
    );
    expect(r.warning, IntakeWarning.tooFastForAnHour);
  });
}
