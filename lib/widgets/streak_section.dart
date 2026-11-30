import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/water_provider.dart';
import '../../utils/home_helpers.dart';

class StreakSection extends StatelessWidget {
  const StreakSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark
        ? const Color(0xFF2A221A)
        : const Color(0xFFFFF1E6);

    final cardBorderColor = isDark
        ? const Color(0xFF4A3724)
        : const Color(0xFFFFE0C2);

    final primaryTextColor = isDark ? Colors.white : Colors.black87;

    final secondaryTextColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF7B8A9A);

    final accentTextColor = isDark
        ? const Color(0xFFFFC78A)
        : const Color(0xFFE67E22);

    return Consumer<WaterProvider>(
      builder: (context, water, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cardBorderColor),
                boxShadow: isDark
                    ? []
                    : const [
                        BoxShadow(
                          color: Color(0x12000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3A2A1D)
                          : const Color(0xFFFFE7CC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      "🔥",
                      style: TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${water.streak} Day Streak",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          water.streak == 0
                              ? "Start building your hydration habit"
                              : "Keep the streak alive",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: accentTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              water.getSmartMessage(),
              style: TextStyle(
                fontSize: 14,
                color: secondaryTextColor,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              getMotivationMessage(water.streak),
              style: TextStyle(
                fontSize: 14,
                color: secondaryTextColor,
                height: 1.35,
              ),
            ),
          ],
        );
      },
    );
  }
}