import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/widgets/profile_form.dart';

void main() {
  test('default draft gives a sensible goal', () {
    expect(ProfileDraft().goalMl, 2450);
  });

  test('age is ignored while "add my age" is off', () {
    final a = ProfileDraft(ageEnabled: false, age: 80);
    final b = ProfileDraft(ageEnabled: false, age: 20);
    expect(a.goalMl, b.goalMl);
    expect(a.ageOrNull, isNull);
  });

  test('age is used once "add my age" is on', () {
    final d = ProfileDraft(ageEnabled: true, age: 80);
    expect(d.ageOrNull, 80);
    expect(d.goalMl, 2250);
  });

  test('we never offer ages below 13', () {
    expect(kMinAge, greaterThanOrEqualTo(13));
  });
}
