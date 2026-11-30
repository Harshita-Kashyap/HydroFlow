import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../providers/water_provider.dart';
import '../utils/home_helpers.dart';
import '../widgets/celebration.dart';
import '../widgets/medicine_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/water_buttons_row.dart';
import '../widgets/water_fact_card.dart';
import '../widgets/water_hero.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final WaterProvider _water;
  bool _wasMet = false;
  bool _celebrating = false;

  @override
  void initState() {
    super.initState();
    _water = context.read<WaterProvider>();
    _wasMet = _isMet(_water);
    _water.addListener(_onWaterChanged);
  }

  @override
  void dispose() {
    _water.removeListener(_onWaterChanged);
    super.dispose();
  }

  bool _isMet(WaterProvider w) => w.goal > 0 && w.consumed >= w.goal;

  // Celebrate once per day, the moment the goal is crossed.
  void _onWaterChanged() {
    if (!mounted) return;

    final met = _isMet(_water);
    if (met && !_wasMet && !_water.goalCelebratedToday) {
      _water.markGoalCelebrated();
      HapticFeedback.heavyImpact();
      setState(() => _celebrating = true);
    }
    _wasMet = met;
  }

  void _confirmReset() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Reset today's intake?"),
          content: const Text('This sets today back to 0 ml.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                _water.resetToday();
                Navigator.pop(dialogContext);
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final water = context.watch<WaterProvider>();

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('HydroFlow 💧', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: c.bg,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (value) {
              if (value == 'reset') _confirmReset();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reset', child: Text("Reset today")),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeSlideIn(
                    child: _Header(userName: water.userName, streak: water.streak),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 70),
                    child: WaterHero(consumed: water.consumed, goal: water.goal),
                  ),
                  const SizedBox(height: 24),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Quick add',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Hold a button to edit',
                          style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 180),
                    child: WaterButtonsRow(),
                  ),
                  const SizedBox(height: 24),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 240),
                    child: NextDoseCard(),
                  ),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 280),
                    child: WaterFactCard(),
                  ),
                ],
              ),
            ),
          ),
          if (_celebrating)
            Positioned.fill(
              child: GoalCelebration(
                onFinished: () {
                  if (mounted) setState(() => _celebrating = false);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.userName, required this.streak});

  final String userName;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                getGreeting(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$userName 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _StreakPill(streak: streak),
      ],
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final active = streak > 0;
    final label = active ? '$streak-day streak' : 'Start a streak';

    return Semantics(
      label: active ? 'Streak: $streak days in a row' : 'No streak yet',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? c.warningSoft : c.accentSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(active ? '🔥' : '💧', style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                label,
                key: ValueKey(label),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? c.warning : c.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
