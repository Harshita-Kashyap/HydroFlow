import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/water_provider.dart';
import 'settings_screen.dart';

class AnalyticsHistoryScreen extends StatelessWidget {
  const AnalyticsHistoryScreen({super.key});

  String _formatDate(String rawDate) {
    try {
      final date = DateTime.parse(rawDate);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return rawDate;
    }
  }

  String _formatDayLabel(String rawDate) {
    try {
      final date = DateTime.parse(rawDate);
      return DateFormat('E').format(date);
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final water = Provider.of<WaterProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final historyEntries = water.getSortedHistoryEntries();
    final average = water.getAverageIntake();
    final bestDay = water.getBestDay();
    final trackedDays = water.getTrackedDaysCount();

    final weeklyHistory = water.getLast7DaysHistory();
    final weeklyTotal = water.getWeeklyTotal();
    final weeklyAverage = water.getWeeklyAverage();
    final weeklyGoalHits = water.getWeeklyGoalHitCount();

    final secondaryTextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF7B8A9A);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'History & Analytics',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              "Track your hydration progress, patterns, and consistency.",
              style: TextStyle(
                fontSize: 14,
                color: secondaryTextColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            const _SectionTitle("Weekly Overview"),
            const SizedBox(height: 14),
            _buildWeeklyChartCard(
              context: context,
              weeklyHistory: weeklyHistory,
              goal: water.goal,
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.25,
              children: [
                _buildStatCard(
                  context: context,
                  title: "Weekly Total",
                  value: "$weeklyTotal ml",
                  icon: Icons.water_drop_outlined,
                  iconBg: isDark
                      ? const Color(0xFF223040)
                      : const Color(0xFFEAF4FF),
                  iconColor: const Color(0xFF2F80ED),
                ),
                _buildStatCard(
                  context: context,
                  title: "Weekly Average",
                  value: "${weeklyAverage.toStringAsFixed(0)} ml",
                  icon: Icons.show_chart_rounded,
                  iconBg: isDark
                      ? const Color(0xFF203328)
                      : const Color(0xFFEAFBF3),
                  iconColor: const Color(0xFF27AE60),
                ),
                _buildStatCard(
                  context: context,
                  title: "Goal Hit Days",
                  value: "$weeklyGoalHits / 7",
                  icon: Icons.flag_outlined,
                  iconBg: isDark
                      ? const Color(0xFF3A2E20)
                      : const Color(0xFFFFF4E5),
                  iconColor: const Color(0xFFF2994A),
                ),
                _buildStatCard(
                  context: context,
                  title: "Tracked Days",
                  value: "$trackedDays",
                  icon: Icons.calendar_month_outlined,
                  iconBg: isDark
                      ? const Color(0xFF2D253D)
                      : const Color(0xFFF3EEFF),
                  iconColor: const Color(0xFF9B51E0),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _SectionTitle("Overall Insights"),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.25,
              children: [
                _buildStatCard(
                  context: context,
                  title: "Today's Intake",
                  value: "${water.consumed} ml",
                  icon: Icons.local_drink_outlined,
                  iconBg: isDark
                      ? const Color(0xFF223040)
                      : const Color(0xFFEAF4FF),
                  iconColor: const Color(0xFF2F80ED),
                ),
                _buildStatCard(
                  context: context,
                  title: "Daily Goal",
                  value: "${water.goal} ml",
                  icon: Icons.track_changes_outlined,
                  iconBg: isDark
                      ? const Color(0xFF3A2E20)
                      : const Color(0xFFFFF4E5),
                  iconColor: const Color(0xFFF2994A),
                ),
                _buildStatCard(
                  context: context,
                  title: "Average Intake",
                  value: "${average.toStringAsFixed(0)} ml",
                  icon: Icons.analytics_outlined,
                  iconBg: isDark
                      ? const Color(0xFF203328)
                      : const Color(0xFFEAFBF3),
                  iconColor: const Color(0xFF27AE60),
                ),
                _buildStatCard(
                  context: context,
                  title: "Current Streak",
                  value: "${water.streak} days",
                  icon: Icons.local_fire_department_outlined,
                  iconBg: isDark
                      ? const Color(0xFF3B2523)
                      : const Color(0xFFFFF1EC),
                  iconColor: const Color(0xFFEB5757),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (bestDay != null)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: _cardDecoration(context),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF3A2E20)
                            : const Color(0xFFFFF4E5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.emoji_events_outlined,
                        color: Color(0xFFF2994A),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Best Day",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${_formatDate(bestDay.key)} • ${bestDay.value} ml",
                            style: TextStyle(
                              fontSize: 13.5,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            const _SectionTitle("History"),
            const SizedBox(height: 14),
            if (historyEntries.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(context),
                child: Text(
                  "No history available yet. Start logging water to see your progress here.",
                  style: TextStyle(
                    fontSize: 14,
                    color: secondaryTextColor,
                    height: 1.4,
                  ),
                ),
              )
            else
              ...historyEntries.map(
                (entry) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(context),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF223040)
                              : const Color(0xFFEAF4FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.water_drop_outlined,
                          color: Color(0xFF2F80ED),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatDate(entry.key),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color:
                                    isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${entry.value} ml consumed",
                              style: TextStyle(
                                fontSize: 13.5,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: water.wasGoalMet(entry.key, entry.value)
                              ? (isDark
                                  ? const Color(0xFF203328)
                                  : const Color(0xFFEAFBF3))
                              : (isDark
                                  ? const Color(0xFF223040)
                                  : const Color(0xFFF7FAFD)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          water.wasGoalMet(entry.key, entry.value) ? "Goal met" : "Logged",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: water.wasGoalMet(entry.key, entry.value)
                                ? const Color(0xFF27AE60)
                                : secondaryTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BoxDecoration(
      color: isDark ? const Color(0xFF18222D) : Colors.white,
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
    );
  }

  Widget _buildWeeklyChartCard({
    required BuildContext context,
    required List<MapEntry<String, int>> weeklyHistory,
    required int goal,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF7B8A9A);
    final primaryTextColor = isDark ? Colors.white : Colors.black87;

    final maxValue = [
      ...weeklyHistory.map((e) => e.value.toDouble()),
      goal.toDouble(),
      500.0,
    ].reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(context),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                "Last 7 Days",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 190,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: weeklyHistory.map((entry) {
                final value = entry.value.toDouble();
                final factor = maxValue == 0 ? 0.0 : value / maxValue;
                final barHeight = (factor * 120).clamp(8.0, 120.0);
                final metGoal = entry.value >= goal;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          entry.value == 0 ? "-" : "${entry.value}",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: metGoal
                                ? const Color(0xFF27AE60)
                                : const Color(0xFF45A9FF),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _formatDayLabel(entry.key),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFFD6E2EE)
                                : const Color(0xFF4F5F70),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _LegendDot(
                color: const Color(0xFF45A9FF),
                label: "Logged",
                textColor: secondaryTextColor,
              ),
              const SizedBox(width: 16),
              _LegendDot(
                color: const Color(0xFF27AE60),
                label: "Goal met",
                textColor: secondaryTextColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(context).copyWith(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF7B8A9A),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : Colors.black87,
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: textColor,
          ),
        ),
      ],
    );
  }
}