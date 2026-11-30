import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/core/format.dart';

void main() {
  test('formatInt adds thousands separators', () {
    expect(formatInt(0), '0');
    expect(formatInt(999), '999');
    expect(formatInt(1000), '1,000');
    expect(formatInt(2450), '2,450');
    expect(formatInt(1234567), '1,234,567');
    expect(formatInt(-4500), '-4,500');
  });

  test('glassesFor rounds to 250 ml glasses and is never below 1', () {
    expect(glassesFor(100), 1);
    expect(glassesFor(250), 1);
    expect(glassesFor(375), 2);
    expect(glassesFor(2450), 10);
  });
}
