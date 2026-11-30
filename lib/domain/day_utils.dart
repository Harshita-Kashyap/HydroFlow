/// Calendar-day helpers. Everything works on the device's LOCAL calendar day.
library;

/// 'yyyy-MM-dd' for the local calendar day of [d]. Locale independent.
String dayKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Midnight at the start of [d]'s local day.
DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// The previous calendar day. Uses calendar arithmetic (not "minus 24 hours")
/// so daylight-saving changes cannot skip or repeat a day.
DateTime previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);
