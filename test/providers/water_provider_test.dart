import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:water_reminder_app/core/constants.dart';
import 'package:water_reminder_app/providers/water_provider.dart';

void main() {
  late Directory dir;
  late Box box;
  late DateTime clock;
  var boxCounter = 0;

  WaterProvider makeProvider() => WaterProvider(
        box: box,
        now: () => clock,
        autoScheduleMidnightCheck: false,
      );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hydroflow_test_');
    Hive.init(dir.path);
    box = await Hive.openBox('test_box_${boxCounter++}');
    clock = DateTime(2026, 11, 9, 9, 0);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  group('streak (BUG-02)', () {
    test('first ever goal day gives a streak of 1', () {
      final p = makeProvider();
      p.addWater(2000);
      expect(p.streak, 1);
    });

    test('goal at 21:00 then at 18:00 next day gives 2 (24-hour bug)', () {
      final p = makeProvider();

      clock = DateTime(2026, 11, 9, 21, 0);
      p.addWater(2000);
      expect(p.streak, 1);

      clock = DateTime(2026, 11, 10, 18, 0);
      p.addWater(2000);
      expect(p.streak, 2);
    });

    test('streak survives while today is still open', () {
      final p = makeProvider();
      p.addWater(2000);

      clock = DateTime(2026, 11, 10, 8, 0);
      p.refreshDayIfNeeded();
      expect(p.streak, 1);
    });

    test('streak decays to 0 once a whole day is missed', () {
      final p = makeProvider();
      p.addWater(2000);

      clock = DateTime(2026, 11, 12, 10, 0); // 3 days later, nothing logged
      p.refreshDayIfNeeded();
      expect(p.streak, 0);
    });

    test('undo below the goal takes the streak back', () {
      final p = makeProvider();
      p.addWater(2000);
      expect(p.streak, 1);

      p.undoLastAdd();
      expect(p.consumed, 0);
      expect(p.streak, 0);
    });

    test('reset today takes the streak back', () {
      final p = makeProvider();
      p.addWater(2000);
      p.resetToday();
      expect(p.streak, 0);
    });
  });

  group('midnight rollover (BUG-03)', () {
    test('adding after midnight counts for the new day', () {
      final p = makeProvider();

      clock = DateTime(2026, 11, 9, 23, 59);
      p.addWater(500);

      clock = DateTime(2026, 11, 10, 0, 1);
      p.refreshDayIfNeeded();
      expect(p.consumed, 0);

      p.addWater(250);
      expect(p.consumed, 250);
      expect(box.get('history_2026-11-09'), 500);
      expect(box.get('history_2026-11-10'), 250);
    });

    test('even without an explicit refresh, addWater starts the new day', () {
      final p = makeProvider();

      clock = DateTime(2026, 11, 9, 23, 59);
      p.addWater(500);

      clock = DateTime(2026, 11, 10, 0, 1);
      p.addWater(250);

      expect(p.consumed, 250);
      expect(box.get('history_2026-11-09'), 500);
      expect(box.get('history_2026-11-10'), 250);
    });

    test('undo after midnight cannot subtract yesterday\'s drink', () {
      final p = makeProvider();

      clock = DateTime(2026, 11, 9, 23, 59);
      p.addWater(500);

      clock = DateTime(2026, 11, 10, 0, 1);
      p.undoLastAdd();

      expect(p.consumed, 0);
      expect(box.get('history_2026-11-09'), 500);
    });

    test('restart on the same day keeps the total, next day starts at 0', () {
      var p = makeProvider();
      p.addWater(500);

      p = makeProvider(); // app restarted, same day
      expect(p.consumed, 500);

      clock = DateTime(2026, 11, 10, 7, 0);
      p = makeProvider(); // app restarted next day
      expect(p.consumed, 0);
    });
  });

  group('goal handling (BUG-04, BUG-12)', () {
    test('changing the goal does not rewrite earlier days', () {
      final p = makeProvider();
      p.addWater(2000); // 9 Nov: met with goal 2000

      clock = DateTime(2026, 11, 10, 9, 0);
      p.refreshDayIfNeeded();
      p.updateGoal(3000);

      expect(p.wasGoalMet('2026-11-09', 2000), isTrue);
      expect(p.wasGoalMet('2026-11-10', 0), isFalse);
      expect(p.getWeeklyGoalHitCount(), 1);
    });

    test('lowering the goal below today\'s total counts today as met', () {
      final p = makeProvider();
      p.addWater(1500);
      expect(p.streak, 0);

      p.updateGoal(1500);
      expect(p.streak, 1);
    });

    test('goal is clamped to the allowed range and the result is returned', () {
      final p = makeProvider();
      expect(p.updateGoal(100), kMinGoalMl);
      expect(p.goal, kMinGoalMl);
      expect(p.updateGoal(99999), kMaxGoalMl);
      expect(p.goal, kMaxGoalMl);
      expect(p.updateGoal(2500), 2500);
    });

    test('drink option size and emoji are limited', () {
      final p = makeProvider();
      p.addWaterContainer(
        emoji: 'abcdefghijkl',
        label: 'Huge',
        subtitle: '',
        amount: 5000,
      );
      final added = p.waterContainers.last;
      expect(added['amount'], kMaxContainerMl);
      expect(added['emoji'], 'abcdefgh');
    });
  });

  group('upgrade from the old storage format', () {
    test('goal-met days are rebuilt from saved history', () async {
      await box.put('history_2026-11-06', 500);
      await box.put('history_2026-11-07', 2500);
      await box.put('history_2026-11-08', 2100);

      final p = makeProvider(); // today is 9 Nov, nothing logged yet
      expect(p.streak, 2); // 7 Nov and 8 Nov met; 6 Nov not
    });
  });
}
