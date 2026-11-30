import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:water_reminder_app/models/medicine.dart';
import 'package:water_reminder_app/providers/medicine_provider.dart';

void main() {
  late Directory dir;
  late Box box;
  late DateTime clock; // 9 Nov 2026 is a Monday
  late List<int> scheduled;
  late List<int> cancelled;
  var boxCounter = 0;

  MedicineProvider make() => MedicineProvider(
        box: box,
        now: () => clock,
        scheduler: (m) async => scheduled.add(m.id),
        canceller: (id) async => cancelled.add(id),
      );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hydroflow_med_test_');
    Hive.init(dir.path);
    box = await Hive.openBox('med_test_box_${boxCounter++}');
    clock = DateTime(2026, 11, 9, 9, 0);
    scheduled = [];
    cancelled = [];
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  group('adding', () {
    test('adds a medicine, sorts and de-duplicates times, schedules it', () async {
      final p = make();
      final m = await p.add(
        name: '  Vitamin D ',
        dose: ' 1 tablet ',
        times: ['20:00', '08:00', '08:00'],
      );

      expect(m, isNotNull);
      expect(m!.name, 'Vitamin D');
      expect(m.dose, '1 tablet');
      expect(m.times, ['08:00', '20:00']);
      expect(p.hasMedicines, isTrue);
      expect(scheduled, [m.id]);
    });

    test('rejects an empty name or no times', () async {
      final p = make();
      expect(await p.add(name: '   ', times: ['08:00']), isNull);
      expect(await p.add(name: 'Iron', times: []), isNull);
      expect(p.hasMedicines, isFalse);
      expect(scheduled, isEmpty);
    });

    test('stops at the maximum number of medicines', () async {
      final p = make();
      for (var i = 0; i < kMaxMedicines; i++) {
        expect(await p.add(name: 'M$i', times: ['08:00']), isNotNull);
      }
      expect(p.canAddMore, isFalse);
      expect(await p.add(name: 'One too many', times: ['08:00']), isNull);
    });

    test('data survives a restart and ids keep counting up', () async {
      final first = await make().add(name: 'Iron', times: ['08:00']);

      final p = make();
      expect(p.medicines.length, 1);
      expect(p.medicines.first.name, 'Iron');

      final second = await p.add(name: 'Zinc', times: ['09:00']);
      expect(second!.id, greaterThan(first!.id));
    });
  });

  group("today's checklist", () {
    test('lists doses in time order across medicines', () async {
      final p = make();
      await p.add(name: 'Evening one', times: ['21:00']);
      await p.add(name: 'Zeta', times: ['08:00']);
      await p.add(name: 'Alpha', times: ['08:00', '14:00']);

      final doses = p.todayDoses;
      expect(
        doses.map((d) => '${d.time} ${d.medicine.name}').toList(),
        ['08:00 Alpha', '08:00 Zeta', '14:00 Alpha', '21:00 Evening one'],
      );
      expect(p.totalToday, 4);
    });

    test('weekday medicines only appear on their days', () async {
      final p = make();
      await p.add(
        name: 'Mon-Wed-Fri',
        times: ['08:00'],
        weekdays: [DateTime.monday, DateTime.wednesday, DateTime.friday],
      );

      expect(p.dosesOn(DateTime(2026, 11, 9)).length, 1); // Monday
      expect(p.dosesOn(DateTime(2026, 11, 10)).length, 0); // Tuesday
      expect(p.dosesOn(DateTime(2026, 11, 11)).length, 1); // Wednesday
    });

    test('ticking a dose updates counts and the next dose', () async {
      final p = make();
      final iron = await p.add(name: 'Iron', times: ['08:00']);
      await p.add(name: 'Zinc', times: ['13:00']);

      expect(p.takenToday, 0);
      expect(p.nextDose!.medicine.name, 'Iron');

      await p.toggleDose(iron!.id, '08:00');
      expect(p.takenToday, 1);
      expect(p.nextDose!.medicine.name, 'Zinc');

      await p.toggleDose(iron.id, '08:00'); // un-tick
      expect(p.takenToday, 0);
      expect(p.nextDose!.medicine.name, 'Iron');
    });

    test('nextDose is null once everything is taken', () async {
      final p = make();
      final iron = await p.add(name: 'Iron', times: ['08:00']);
      await p.toggleDose(iron!.id, '08:00');
      expect(p.nextDose, isNull);
    });

    test('ticks are kept across a restart, and reset on a new day', () async {
      var p = make();
      final iron = await p.add(name: 'Iron', times: ['08:00']);
      await p.toggleDose(iron!.id, '08:00');

      p = make();
      expect(p.takenToday, 1);

      clock = DateTime(2026, 11, 10, 8, 0);
      expect(p.takenToday, 0);
      expect(p.totalToday, 1);
    });

    test('ticking an unknown dose does nothing', () async {
      final p = make();
      final iron = await p.add(name: 'Iron', times: ['08:00']);
      await p.toggleDose(999, '08:00');
      await p.toggleDose(iron!.id, '23:59');
      expect(p.takenToday, 0);
    });
  });

  group('editing and removing', () {
    test('changing times reschedules and drops ticks for removed times', () async {
      final p = make();
      final m = await p.add(name: 'Iron', times: ['08:00', '20:00']);
      await p.toggleDose(m!.id, '20:00');
      expect(p.takenToday, 1);

      scheduled.clear();
      await p.update(m.copyWith(times: ['08:00']));

      expect(p.medicines.first.times, ['08:00']);
      expect(p.takenToday, 0);
      expect(scheduled, [m.id]);
    });

    test('update ignores an empty name or no times', () async {
      final p = make();
      final m = await p.add(name: 'Iron', times: ['08:00']);
      await p.update(m!.copyWith(name: '  '));
      await p.update(m.copyWith(times: []));
      expect(p.medicines.first.name, 'Iron');
      expect(p.medicines.first.times, ['08:00']);
    });

    test('remove deletes the medicine, its ticks and its reminders', () async {
      final p = make();
      final m = await p.add(name: 'Iron', times: ['08:00']);
      await p.toggleDose(m!.id, '08:00');

      await p.remove(m.id);

      expect(p.hasMedicines, isFalse);
      expect(p.takenToday, 0);
      expect(cancelled, [m.id]);
    });

    test('deleteAll cancels every reminder and empties the list', () async {
      final p = make();
      final a = await p.add(name: 'A', times: ['08:00']);
      final b = await p.add(name: 'B', times: ['09:00']);

      await p.deleteAll();

      expect(p.hasMedicines, isFalse);
      expect(cancelled.toSet(), {a!.id, b!.id});
    });

    test('rescheduleAll and cancelAllReminders keep the data', () async {
      final p = make();
      await p.add(name: 'A', times: ['08:00']);
      await p.add(name: 'B', times: ['09:00']);

      scheduled.clear();
      await p.rescheduleAll();
      expect(scheduled.length, 2);

      await p.cancelAllReminders();
      expect(cancelled.length, 2);
      expect(p.medicines.length, 2);
    });
  });

  group('storage', () {
    test('ticks older than 90 days are dropped on load', () async {
      await box.put('medicines', [
        {'id': 1, 'name': 'Iron', 'dose': '', 'times': ['08:00'], 'weekdays': <int>[]},
      ]);
      await box.put('nextId', 2);
      await box.put('taken', {
        '2026-01-01': ['1@08:00'], // long ago
        '2026-11-08': ['1@08:00'], // yesterday
      });

      final p = make();
      expect(p.dosesOn(DateTime(2026, 1, 1)).first.taken, isFalse);
      expect(p.dosesOn(DateTime(2026, 11, 8)).first.taken, isTrue);
    });
  });

  group('Medicine model', () {
    test('daysLabel', () {
      expect(Medicine(id: 1, name: 'A', times: ['08:00']).daysLabel, 'Every day');
      expect(
        Medicine(id: 1, name: 'A', times: ['08:00'], weekdays: [5, 1, 3]).daysLabel,
        'Mon, Wed, Fri',
      );
      expect(
        Medicine(id: 1, name: 'A', times: ['08:00'], weekdays: [1, 2, 3, 4, 5, 6, 7])
            .isEveryDay,
        isTrue,
      );
    });

    test('time helpers', () {
      expect(minutesOfTime('08:30'), 510);
      expect(minutesOfTime('bad'), 0);
      expect(timeOfMinutes(510), '08:30');
      expect(timeOfMinutes(24 * 60 + 5), '00:05');
    });

    test('map round trip', () {
      final m = Medicine(
        id: 7,
        name: 'Iron',
        dose: '1 tablet',
        times: ['20:00', '08:00'],
        weekdays: [3, 1],
      );
      final back = Medicine.fromMap(m.toMap());
      expect(back.id, 7);
      expect(back.name, 'Iron');
      expect(back.times, ['08:00', '20:00']);
      expect(back.weekdays, [1, 3]);
    });
  });
}