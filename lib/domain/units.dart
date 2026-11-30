/// Volume units (FEAT-03). The app stores everything in millilitres and only
/// converts for display and input.
enum VolumeUnit { ml, flOz }

/// Exact definition of one US fluid ounce.
const double mlPerUsFlOz = 29.5735295625;

/// [ml] expressed in [unit].
double mlToUnit(int ml, VolumeUnit unit) =>
    unit == VolumeUnit.ml ? ml.toDouble() : ml / mlPerUsFlOz;

/// A value typed by the user in [unit], converted to whole millilitres.
int unitToMl(double value, VolumeUnit unit) =>
    unit == VolumeUnit.ml ? value.round() : (value * mlPerUsFlOz).round();

/// Short display text, e.g. "250 ml" or "8.5 fl oz".
String formatVolume(int ml, VolumeUnit unit) {
  if (unit == VolumeUnit.ml) return '$ml ml';
  var text = mlToUnit(ml, unit).toStringAsFixed(1);
  if (text.endsWith('.0')) text = text.substring(0, text.length - 2);
  return '$text fl oz';
}
