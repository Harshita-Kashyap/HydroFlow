import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/utils/water_goal_calculator.dart';

int calc(int? age, String gender, double kg, String activity, String climate) =>
    WaterGoalCalculator.calculate(
      age: age,
      gender: gender,
      weightKg: kg,
      activity: activity,
      climate: climate,
    );

void main() {
  group('calculate', () {
    test('typical adult, moderate activity', () {
      expect(calc(25, 'male', 70, 'moderate', 'normal'), 2550);
    });

    test('sedentary woman', () {
      expect(calc(30, 'female', 60, 'sedentary', 'normal'), 1800);
    });

    test('active man in a hot climate', () {
      expect(calc(30, 'male', 80, 'active', 'hot'), 3950);
    });

    test('older adult adjustment', () {
      expect(calc(60, 'female', 65, 'moderate', 'normal'), 2000);
    });

    test('gender "other" gets no gender adjustment', () {
      expect(calc(30, 'other', 70, 'moderate', 'normal'), 2450);
    });

    test('result is clamped to 1200-5000 ml', () {
      expect(calc(12, 'female', 30, 'sedentary', 'normal'), 1200);
      expect(calc(30, 'male', 180, 'very_active', 'hot'), 5000);
    });

    test('age is optional: leaving it out means no age adjustment', () {
      expect(calc(null, 'male', 70, 'moderate', 'normal'), 2550);
      expect(calc(null, 'male', 70, 'moderate', 'normal'),
          calc(25, 'male', 70, 'moderate', 'normal'));
    });

    test('giving an age fine-tunes the goal', () {
      expect(calc(15, 'male', 70, 'moderate', 'normal'), 2200);
      expect(calc(60, 'male', 70, 'moderate', 'normal'), 2350);
    });

    test('always a multiple of 50', () {
      for (final w in [45.0, 52.5, 68.0, 91.5, 120.0]) {
        expect(calc(35, 'female', w, 'active', 'normal') % 50, 0);
      }
    });
  });

  group('explain / factors', () {
    test('explanation carries the not-medical-advice note', () {
      final text = WaterGoalCalculator.explain(
        goalMl: 2450,
        activity: 'moderate',
        climate: 'normal',
      );
      expect(text, contains('2450 ml'));
      expect(text, contains('~10 glasses'));
      expect(text, contains('not medical advice'));
      expect(text, isNot(contains('we recommend')));
    });

    test('hot climate is mentioned', () {
      final text = WaterGoalCalculator.explain(
        goalMl: 3000,
        activity: 'active',
        climate: 'hot',
      );
      expect(text, contains('warm climate'));
    });

    test('breakdown says when no age was given', () {
      final rows = WaterGoalCalculator.factors(
        gender: 'female',
        age: null,
        weightKg: 60,
        activity: 'moderate',
        climate: 'normal',
      );
      expect(rows.any((r) => r.detail.contains('Not given')), isTrue);
    });

    test('breakdown has one row per factor', () {
      final rows = WaterGoalCalculator.factors(
        gender: 'male',
        age: 30,
        weightKg: 70,
        activity: 'moderate',
        climate: 'normal',
      );
      expect(rows.length, 5);
    });
  });
}
