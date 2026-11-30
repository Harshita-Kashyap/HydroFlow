import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/water_provider.dart';
import '../core/constants.dart';

void showSettingsSheet(BuildContext context) {
  final water = Provider.of<WaterProvider>(context, listen: false);
  final nameController = TextEditingController(text: water.userName);
  final goalController = TextEditingController(text: water.goal.toString());

  final isDark = Theme.of(context).brightness == Brightness.dark;

  final sheetBg = isDark ? const Color(0xFF0F1720) : const Color(0xFFF8FBFF);
  final cardBg = isDark ? const Color(0xFF18222D) : Colors.white;
  final fieldBg = isDark ? const Color(0xFF223040) : Colors.white;
  final primaryText = isDark ? Colors.white : Colors.black87;
  final secondaryText =
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF7B8A9A);
  final labelText =
      isDark ? const Color(0xFFD6E2EE) : const Color(0xFF4F5F70);
  final borderColor =
      isDark ? const Color(0xFF314255) : const Color(0xFFE3EAF2);
  final infoBg = isDark ? const Color(0xFF223040) : const Color(0xFFEAF4FF);
  final handleColor =
      isDark ? const Color(0xFF314255) : Colors.grey.shade300;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(30),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: handleColor,
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                const SizedBox(height: 18),

                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4FACFE), Color(0xFF00F2FE)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: isDark
                        ? []
                        : const [
                            BoxShadow(
                              color: Color(0x334FACFE),
                              blurRadius: 14,
                              offset: Offset(0, 6),
                            ),
                          ],
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  "Profile & Goal",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Personalize your name and daily hydration target.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: secondaryText,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 24),

                _SectionLabel("Your Name", color: labelText),
                const SizedBox(height: 8),
                TextField(
                  controller: nameController,
                  textInputAction: TextInputAction.next,
                  style: TextStyle(color: primaryText),
                  decoration: _inputDecoration(
                    hintText: "Enter your name",
                    prefixIcon: Icons.person_outline_rounded,
                    fillColor: fieldBg,
                    borderColor: borderColor,
                    hintColor: secondaryText,
                    iconColor: secondaryText,
                    textColor: primaryText,
                  ),
                ),

                const SizedBox(height: 18),

                _SectionLabel("Daily Goal", color: labelText),
                const SizedBox(height: 8),
                TextField(
                  controller: goalController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  style: TextStyle(color: primaryText),
                  decoration: _inputDecoration(
                    hintText: "Enter goal in ml",
                    prefixIcon: Icons.local_drink_outlined,
                    suffixText: "ml",
                    fillColor: fieldBg,
                    borderColor: borderColor,
                    hintColor: secondaryText,
                    iconColor: secondaryText,
                    textColor: primaryText,
                  ),
                ),

                const SizedBox(height: 22),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: infoBg,
                    borderRadius: BorderRadius.circular(18),
                    border: isDark
                        ? Border.all(color: const Color(0xFF314255))
                        : null,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF2F80ED),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "A common daily goal is around 2000–3000 ml, but you can customize it however you like.",
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFFD6E2EE)
                                : const Color(0xFF4F5F70),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: const Color(0xFF2F80ED),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () {
                      final name = nameController.text.trim();
                      final goal = int.tryParse(goalController.text);

                      if (name.isNotEmpty) {
                        water.updateUserName(name);
                      }

                      if (goal != null && goal > 0) {
                        final applied = water.updateGoal(goal);
                        if (applied != goal) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Goal set to $applied ml '
                                '(allowed range: $kMinGoalMl-$kMaxGoalMl ml)',
                              ),
                            ),
                          );
                        }
                      }

                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text(
                      "Save Changes",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
    },
  );
}

InputDecoration _inputDecoration({
  required String hintText,
  required IconData prefixIcon,
  required Color fillColor,
  required Color borderColor,
  required Color hintColor,
  required Color iconColor,
  required Color textColor,
  String? suffixText,
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: TextStyle(color: hintColor),
    suffixText: suffixText,
    suffixStyle: TextStyle(
      color: hintColor,
      fontWeight: FontWeight.w600,
    ),
    filled: true,
    fillColor: fillColor,
    prefixIcon: Icon(prefixIcon, color: iconColor),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 18,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: borderColor),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: borderColor),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(
        color: Color(0xFF2F80ED),
        width: 1.5,
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionLabel(
    this.text, {
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}