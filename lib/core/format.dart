/// 1250 -> "1,250"
String formatInt(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

/// Rough number of 250 ml glasses, never below 1.
int glassesFor(int ml) {
  final glasses = (ml / 250).round();
  return glasses < 1 ? 1 : glasses;
}
