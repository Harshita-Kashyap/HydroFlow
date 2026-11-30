import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:water_reminder_app/providers/water_provider.dart';

void main() {
  late Directory dir;
  late Box box;
  var boxCounter = 0;

  WaterProvider makeProvider() => WaterProvider(
        box: box,
        now: () => DateTime(2026, 11, 9, 9, 0),
        autoScheduleMidnightCheck: false,
      );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hydroflow_ob_test_');
    Hive.init(dir.path);
    box = await Hive.openBox('ob_test_box_${boxCounter++}');
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('a fresh install must go through onboarding', () {
    expect(makeProvider().hasCompletedOnboarding, isFalse);
  });

  test('quitting during onboarding does not skip it next time', () {
    makeProvider();
    expect(makeProvider().hasCompletedOnboarding, isFalse);
  });

  test('existing users with a saved name skip onboarding', () async {
    await box.put('userName', 'Asha');
    final p = makeProvider();
    expect(p.hasCompletedOnboarding, isTrue);
    expect(p.userName, 'Asha'); // their data is untouched
  });

  test('existing users with drink history skip onboarding', () async {
    await box.put('history_2026-11-08', 1800);
    expect(makeProvider().hasCompletedOnboarding, isTrue);
  });

  test('finishing onboarding survives a restart', () {
    makeProvider().markOnboardingComplete();
    expect(makeProvider().hasCompletedOnboarding, isTrue);
  });

  group('profile', () {
    test('profile is saved and reloaded, including an optional age', () {
      makeProvider().saveProfile(
        age: 31,
        gender: 'female',
        weightKg: 58.5,
        activity: 'active',
        climate: 'hot',
      );

      final p = makeProvider();
      expect(p.userAge, 31);
      expect(p.userGender, 'female');
      expect(p.userWeightKg, 58.5);
      expect(p.userActivity, 'active');
      expect(p.userClimate, 'hot');
    });

    test('age is not asked for: it stays empty unless provided', () {
      expect(makeProvider().userAge, isNull);

      makeProvider().saveProfile(
        gender: 'other',
        weightKg: 70,
        activity: 'moderate',
        climate: 'normal',
      );
      expect(makeProvider().userAge, isNull);
    });

    test('an age can be removed again', () {
      makeProvider().saveProfile(
        age: 40,
        gender: 'male',
        weightKg: 80,
        activity: 'moderate',
        climate: 'normal',
      );
      expect(makeProvider().userAge, 40);

      makeProvider().saveProfile(
        age: null,
        gender: 'male',
        weightKg: 80,
        activity: 'moderate',
        climate: 'normal',
      );
      expect(makeProvider().userAge, isNull);
    });
  });

  group('medicine feature switch', () {
    test('is off by default and the choice is remembered', () {
      expect(makeProvider().medicineEnabled, isFalse);

      makeProvider().setMedicineEnabled(true);
      expect(makeProvider().medicineEnabled, isTrue);

      makeProvider().setMedicineEnabled(false);
      expect(makeProvider().medicineEnabled, isFalse);
    });
  });

  group('goal celebration', () {
    test('is shown once per day', () {
      final p = makeProvider();
      expect(p.goalCelebratedToday, isFalse);

      p.markGoalCelebrated();
      expect(p.goalCelebratedToday, isTrue);

      // remembered after a restart on the same day
      expect(makeProvider().goalCelebratedToday, isTrue);
    });

    test('a new day can be celebrated again', () {
      var now = DateTime(2026, 11, 9, 9, 0);
      final p = WaterProvider(
        box: box,
        now: () => now,
        autoScheduleMidnightCheck: false,
      );
      p.markGoalCelebrated();

      now = DateTime(2026, 11, 10, 9, 0);
      p.refreshDayIfNeeded();
      expect(p.goalCelebratedToday, isFalse);
    });
  });

  test('Phase 0 behaviour is still in place (streak, rollover)', () {
    final p = makeProvider();
    p.addWater(2000);
    expect(p.streak, 1);
  });
}
