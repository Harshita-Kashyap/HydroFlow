import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/water_provider.dart';
import '../services/medicine_feature.dart';
import '../sheets/goal_calculator_sheet.dart';
import '../sheets/settings_sheet.dart';
import 'reminder_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final water = context.watch<WaterProvider>();
    final isDark = water.isDarkMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          "Settings",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            "Manage your profile, water goals, and reminder preferences.",
            style: TextStyle(
              fontSize: 14,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF7B8A9A),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            "Preferences",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 14),
          _buildSettingsCard(
            context: context,
            isDark: isDark,
            icon: Icons.dark_mode_outlined,
            iconBg: isDark
                ? const Color(0xFF223040)
                : const Color(0xFFEAF4FF),
            iconColor: isDark
                ? const Color(0xFF8EC5FF)
                : const Color(0xFF2F80ED),
            title: "Dark Mode",
            subtitle: "Switch between light and dark appearance",
            trailing: Switch(
              value: water.isDarkMode,
              onChanged: (value) {
                water.toggleDarkMode(value);
              },
            ),
            onTap: () {
              water.toggleDarkMode(!water.isDarkMode);
            },
          ),
          const SizedBox(height: 16),
          _buildSettingsCard(
            context: context,
            isDark: isDark,
            icon: Icons.person_outline_rounded,
            iconBg: isDark
                ? const Color(0xFF223040)
                : const Color(0xFFEAF4FF),
            iconColor: isDark
                ? const Color(0xFF8EC5FF)
                : const Color(0xFF2F80ED),
            title: "Profile & Goal",
            subtitle: "Edit your name and daily water goal",
            onTap: () {
              showSettingsSheet(context);
            },
          ),
          const SizedBox(height: 16),
          _buildSettingsCard(
            context: context,
            isDark: isDark,
            icon: Icons.calculate_outlined,
            iconBg: isDark
                ? const Color(0xFF223040)
                : const Color(0xFFEAF4FF),
            iconColor: isDark
                ? const Color(0xFF8EC5FF)
                : const Color(0xFF2F80ED),
            title: "Goal calculator",
            subtitle: "Recalculate from weight, activity and (optionally) age",
            onTap: () {
              showGoalCalculatorSheet(context);
            },
          ),
          const SizedBox(height: 16),
          _buildSettingsCard(
            context: context,
            isDark: isDark,
            icon: Icons.medication_outlined,
            iconBg: isDark
                ? const Color(0xFF2A2340)
                : const Color(0xFFF1EBFF),
            iconColor: isDark
                ? const Color(0xFFB58CFF)
                : const Color(0xFF6D3FD0),
            title: "Medicine reminders",
            subtitle: "Show a Medicine tab with a daily checklist",
            trailing: Switch(
              value: water.medicineEnabled,
              onChanged: (value) {
                setMedicineFeature(context, value);
              },
            ),
            onTap: () {
              setMedicineFeature(context, !water.medicineEnabled);
            },
          ),
          const SizedBox(height: 16),
          _buildSettingsCard(
            context: context,
            isDark: isDark,
            icon: Icons.notifications_none_rounded,
            iconBg: isDark
                ? const Color(0xFF203328)
                : const Color(0xFFEAFBF3),
            iconColor: isDark
                ? const Color(0xFF7CE3A3)
                : const Color(0xFF27AE60),
            title: "Reminder Settings",
            subtitle: "Choose hourly reminders or custom times",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ReminderSettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard({
    required BuildContext context,
    required bool isDark,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return Material(
      color: isDark ? const Color(0xFF18222D) : Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: isDark
                ? Border.all(color: const Color(0xFF243241))
                : null,
            boxShadow: isDark
                ? []
                : const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF7B8A9A),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              trailing ??
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF223040)
                          : const Color(0xFFF3F7FB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF7B8A9A),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}