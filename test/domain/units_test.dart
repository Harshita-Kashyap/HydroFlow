import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/domain/units.dart';

void main() {
  test('ml stays ml', () {
    expect(mlToUnit(250, VolumeUnit.ml), 250);
    expect(unitToMl(250, VolumeUnit.ml), 250);
    expect(formatVolume(250, VolumeUnit.ml), '250 ml');
  });

  test('ml to US fluid ounces', () {
    expect(mlToUnit(500, VolumeUnit.flOz), closeTo(16.907, 0.001));
  });

  test('fluid ounces to ml rounds to whole ml', () {
    expect(unitToMl(8, VolumeUnit.flOz), 237);
    expect(unitToMl(16, VolumeUnit.flOz), 473);
  });

  test('formatting trims a trailing .0', () {
    expect(formatVolume(237, VolumeUnit.flOz), '8 fl oz');
    expect(formatVolume(250, VolumeUnit.flOz), '8.5 fl oz');
    expect(formatVolume(500, VolumeUnit.flOz), '16.9 fl oz');
  });
}
