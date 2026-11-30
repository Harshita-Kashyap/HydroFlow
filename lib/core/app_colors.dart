import 'package:flutter/material.dart';

/// Colour tokens for the new screens. Values keep the look of the existing
/// app, but text colours were darkened/lightened to reach WCAG AA contrast
/// (4.5:1) on their backgrounds.
class AppColors {
  AppColors._(this.isDark);

  factory AppColors.of(BuildContext context) =>
      AppColors._(Theme.of(context).brightness == Brightness.dark);

  final bool isDark;

  Color get bg => isDark ? const Color(0xFF0F1720) : const Color(0xFFF4F7FF);
  Color get card => isDark ? const Color(0xFF18222D) : Colors.white;
  Color get cardAlt =>
      isDark ? const Color(0xFF223040) : const Color(0xFFEAF4FF);
  Color get border =>
      isDark ? const Color(0xFF243241) : const Color(0xFFE6EDF5);

  Color get textPrimary => isDark ? Colors.white : const Color(0xFF16202B);
  Color get textSecondary =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF5B6B7B);

  /// Accent used for text and filled buttons.
  Color get accent =>
      isDark ? const Color(0xFF5DA9FF) : const Color(0xFF1C69CC);

  /// Text/icon colour that sits on top of [accent].
  Color get onAccent => isDark ? const Color(0xFF0F1720) : Colors.white;

  Color get accentSoft =>
      isDark ? const Color(0xFF223040) : const Color(0xFFEAF4FF);

  Color get waterTop => const Color(0xFF6CB8FF);
  Color get waterBottom => const Color(0xFF2F80ED);

  Color get success =>
      isDark ? const Color(0xFF7CE3A3) : const Color(0xFF1A7F45);
  Color get successSoft =>
      isDark ? const Color(0xFF203328) : const Color(0xFFEAFBF3);

  Color get warning =>
      isDark ? const Color(0xFFFFC78A) : const Color(0xFFB45309);
  Color get warningSoft =>
      isDark ? const Color(0xFF3A2A1D) : const Color(0xFFFFF1E6);

  Color get danger => const Color(0xFFEB5757);

  Color get medicine =>
      isDark ? const Color(0xFFB58CFF) : const Color(0xFF6D3FD0);
  Color get medicineSoft =>
      isDark ? const Color(0xFF2A2340) : const Color(0xFFF1EBFF);
  Color get onMedicine => isDark ? const Color(0xFF0F1720) : Colors.white;

  List<BoxShadow> get cardShadow => isDark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ];
}
