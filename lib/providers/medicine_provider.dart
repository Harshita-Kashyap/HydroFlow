import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../domain/day_utils.dart';
import '../models/medicine.dart';

/// Schedules reminders for one medicine. Injected so tests need no plugins.
typedef MedicineScheduler = Future<void> Function(Medicine medicine);

/// Cancels the reminders of the medicine with this id.
typedef MedicineCanceller = Future<void> Function(int medicineId);

const int kMaxMedicines = 30;
const int kMaxTimesPerMedicine = 8;
const int _keepTakenDays = 90;

/// Medicines, today's checklist and reminder scheduling. Optional feature:
/// the app only shows it when the user turned it on.
class MedicineProvider extends ChangeNotifier {
  MedicineProvider({
    Box? box,
    DateTime Function()? now,
    MedicineScheduler? scheduler,
    MedicineCanceller? canceller,
  })  : _box = box ?? Hive.box('medicineBox'),
        _now = now ?? DateTime.now,
        _scheduler = scheduler,
        _canceller = canceller {
    _load();
  }

  final Box _box;
  final DateTime Function() _now;
  final MedicineScheduler? _scheduler;
  final MedicineCanceller? _canceller;

  List<Medicine> _medicines = [];

  /// Maps a day key to a set of entries shaped like `medicineId@HH:mm`.
  Map<String, Set<String>> _taken = {};
  int _nextId = 1;

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  bool get hasMedicines => _medicines.isNotEmpty;
  bool get canAddMore => _medicines.length < kMaxMedicines;

  Medicine? byId(int id) {
    for (final m in _medicines) {
      if (m.id == id) return m;
    }
    return null;
  }

  // ------------------------------------------------------------------ load/save
  void _load() {
    final stored = _box.get('medicines');
    if (stored is List) {
      _medicines = stored
          .whereType<Map>()
          .map((m) => Medicine.fromMap(m))
          .toList();
    }

    _nextId = _box.get('nextId', defaultValue: 1) as int;
    for (final m in _medicines) {
      if (m.id >= _nextId) _nextId = m.id + 1;
    }

    final takenStored = _box.get('taken');
    if (takenStored is Map) {
      final cutoff = dayKey(
        DateTime(_now().year, _now().month, _now().day - _keepTakenDays),
      );
      takenStored.forEach((key, value) {
        final day = key.toString();
        if (day.compareTo(cutoff) >= 0 && value is List) {
          _taken[day] = value.map((e) => e.toString()).toSet();
        }
      });
    }
  }

  /// Writes everything in a single awaited batch. Awaiting matters: callers
  /// (and tests) must not close the box while a write is still in flight.
  Future<void> _save() async {
    if (!_box.isOpen) return;
    await _box.putAll({
      'medicines': _medicines.map((m) => m.toMap()).toList(),
      'nextId': _nextId,
      'taken': {
        for (final e in _taken.entries) e.key: e.value.toList(),
      },
    });
  }

  // ------------------------------------------------------------------ edit
  /// Adds a medicine and schedules its reminders. Returns the new medicine,
  /// or null if the input is invalid or the limit is reached.
  Future<Medicine?> add({
    required String name,
    String dose = '',
    required List<String> times,
    List<int> weekdays = const [],
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || times.isEmpty || !canAddMore) return null;

    final medicine = Medicine(
      id: _nextId++,
      name: cleanName,
      dose: dose.trim(),
      times: times.take(kMaxTimesPerMedicine).toList(),
      weekdays: weekdays,
    );

    _medicines = [..._medicines, medicine];
    notifyListeners();
    await _save();

    await _scheduler?.call(medicine);
    return medicine;
  }

  Future<void> update(Medicine updated) async {
    final index = _medicines.indexWhere((m) => m.id == updated.id);
    if (index < 0) return;
    if (updated.name.trim().isEmpty || updated.times.isEmpty) return;

    final list = [..._medicines];
    list[index] = updated.copyWith(
      name: updated.name.trim(),
      dose: updated.dose.trim(),
      times: updated.times.take(kMaxTimesPerMedicine).toList(),
    );
    _medicines = list;

    // Doses that no longer exist cannot stay ticked.
    _dropOrphanTaken();
    notifyListeners();
    await _save();

    await _scheduler?.call(_medicines[index]);
  }

  Future<void> remove(int id) async {
    _medicines = _medicines.where((m) => m.id != id).toList();
    for (final set in _taken.values) {
      set.removeWhere((entry) => entry.startsWith('$id@'));
    }
    notifyListeners();
    await _save();

    await _canceller?.call(id);
  }

  void _dropOrphanTaken() {
    for (final set in _taken.values) {
      set.removeWhere((entry) {
        final at = entry.indexOf('@');
        if (at < 0) return true;
        final id = int.tryParse(entry.substring(0, at));
        final time = entry.substring(at + 1);
        final m = id == null ? null : byId(id);
        return m == null || !m.times.contains(time);
      });
    }
  }

  // ------------------------------------------------------------------ reminders
  /// Re-registers every medicine's reminders (app start, timezone change,
  /// feature switched back on).
  Future<void> rescheduleAll() async {
    final scheduler = _scheduler;
    if (scheduler == null) return;
    for (final m in _medicines) {
      await scheduler(m);
    }
  }

  /// Cancels every reminder but keeps the data (feature switched off).
  Future<void> cancelAllReminders() async {
    final canceller = _canceller;
    if (canceller == null) return;
    for (final m in _medicines) {
      await canceller(m.id);
    }
  }

  /// Deletes all medicines and history.
  Future<void> deleteAll() async {
    await cancelAllReminders();
    _medicines = [];
    _taken = {};
    notifyListeners();
    await _save();
  }

  // ------------------------------------------------------------------ checklist
  /// All doses scheduled on [day], earliest first.
  List<DoseItem> dosesOn(DateTime day) {
    final taken = _taken[dayKey(day)] ?? const <String>{};
    final items = <DoseItem>[];

    for (final m in _medicines) {
      if (!m.appliesOn(day)) continue;
      for (final time in m.times) {
        items.add(DoseItem(
          medicine: m,
          time: time,
          taken: taken.contains('${m.id}@$time'),
        ));
      }
    }

    items.sort((a, b) {
      final byTime = a.minutes.compareTo(b.minutes);
      return byTime != 0
          ? byTime
          : a.medicine.name
              .toLowerCase()
              .compareTo(b.medicine.name.toLowerCase());
    });
    return items;
  }

  List<DoseItem> get todayDoses => dosesOn(_now());
  int get takenToday => todayDoses.where((d) => d.taken).length;
  int get totalToday => todayDoses.length;

  /// The first dose today that is not taken yet (overdue ones count), or null.
  DoseItem? get nextDose {
    for (final d in todayDoses) {
      if (!d.taken) return d;
    }
    return null;
  }

  /// Ticks or un-ticks today's dose.
  Future<void> toggleDose(int medicineId, String time) async {
    final today = dayKey(_now());
    final medicine = byId(medicineId);
    if (medicine == null || !medicine.times.contains(time)) return;

    final entry = '$medicineId@$time';
    final set = _taken.putIfAbsent(today, () => <String>{});
    if (!set.remove(entry)) set.add(entry);

    notifyListeners();
    await _save();
  }
}