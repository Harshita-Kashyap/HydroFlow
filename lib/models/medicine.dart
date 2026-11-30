/// A medicine the user wants to be reminded about.
class Medicine {
  Medicine({
    required this.id,
    required this.name,
    this.dose = '',
    required List<String> times,
    List<int> weekdays = const [],
  })  : times = _sortedTimes(times),
        weekdays = _sortedDays(weekdays);

  final int id;
  final String name;

  /// Free text such as "1 tablet" or "5 ml". Shown as typed, never interpreted.
  final String dose;

  /// 'HH:mm' strings, ascending.
  final List<String> times;

  /// 1 = Monday ... 7 = Sunday. Empty means every day.
  final List<int> weekdays;

  bool get isEveryDay => weekdays.isEmpty || weekdays.length == 7;

  bool appliesOn(DateTime day) => isEveryDay || weekdays.contains(day.weekday);

  Medicine copyWith({
    String? name,
    String? dose,
    List<String>? times,
    List<int>? weekdays,
  }) {
    return Medicine(
      id: id,
      name: name ?? this.name,
      dose: dose ?? this.dose,
      times: times ?? this.times,
      weekdays: weekdays ?? this.weekdays,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'dose': dose,
        'times': times,
        'weekdays': weekdays,
      };

  factory Medicine.fromMap(Map<dynamic, dynamic> map) {
    return Medicine(
      id: map['id'] as int,
      name: (map['name'] ?? '') as String,
      dose: (map['dose'] ?? '') as String,
      times: ((map['times'] ?? const []) as List).map((e) => e.toString()).toList(),
      weekdays:
          ((map['weekdays'] ?? const []) as List).map((e) => e as int).toList(),
    );
  }

  /// "Every day" or "Mon, Wed, Fri".
  String get daysLabel {
    if (isEveryDay) return 'Every day';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return weekdays.map((d) => names[d - 1]).join(', ');
  }
}

/// One scheduled dose on one day.
class DoseItem {
  const DoseItem({
    required this.medicine,
    required this.time,
    required this.taken,
  });

  final Medicine medicine;

  /// 'HH:mm'
  final String time;
  final bool taken;

  int get minutes => minutesOfTime(time);
}

/// 'HH:mm' -> minutes after midnight. Returns 0 for malformed input.
int minutesOfTime(String time) {
  final parts = time.split(':');
  if (parts.length != 2) return 0;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  return h * 60 + m;
}

/// Minutes after midnight -> 'HH:mm'.
String timeOfMinutes(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

List<String> _sortedTimes(List<String> input) {
  final unique = input.toSet().toList();
  unique.sort((a, b) => minutesOfTime(a).compareTo(minutesOfTime(b)));
  return List.unmodifiable(unique);
}

List<int> _sortedDays(List<int> input) {
  final unique = input.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
  return List.unmodifiable(unique);
}
