import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/format.dart';
import '../../utils/water_goal_calculator.dart';
import '../../widgets/motion.dart';
import '../../widgets/profile_form.dart';

/// Common layout for an onboarding page: a title block and a list of
/// children that glide in one after another.
class OnbPage extends StatelessWidget {
  const OnbPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.header,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null) header!,
          FadeSlideIn(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 28,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: Text(
              subtitle,
              style: TextStyle(fontSize: 15, height: 1.45, color: c.textSecondary),
            ),
          ),
          const SizedBox(height: 22),
          for (var i = 0; i < children.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 120 + i * 70),
              child: children[i],
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 1. welcome
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.onSkip});

  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    Widget benefit(String emoji, String title, String text) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return OnbPage(
      header: const Padding(
        padding: EdgeInsets.only(top: 6, bottom: 18),
        child: Center(child: _BreathingDrop()),
      ),
      title: 'Stay hydrated, effortlessly',
      subtitle: 'Set up takes under a minute. No account, no ads.',
      children: [
        benefit('🎯', 'A goal made for you',
            'Based on your body, activity and climate'),
        benefit('🔔', 'Reminders that fit your day',
            'Hourly or at the times you choose'),
        benefit('💊', 'Medicine reminders, if you want them',
            'Optional. You decide in a moment'),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onSkip,
            child: Text(
              'Skip setup',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: c.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A water drop that gently "breathes" inside soft rings.
class _BreathingDrop extends StatefulWidget {
  const _BreathingDrop();

  @override
  State<_BreathingDrop> createState() => _BreathingDropState();
}

class _BreathingDropState extends State<_BreathingDrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return SizedBox(
      width: 150,
      height: 150,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_controller.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 150 - 14 * (1 - t),
                height: 150 - 14 * (1 - t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.accentSoft.withValues(alpha: 0.55),
                ),
              ),
              Container(
                width: 112 + 8 * t,
                height: 112 + 8 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.accentSoft,
                ),
              ),
              Transform.scale(
                scale: 0.94 + 0.1 * t,
                child: const Text('💧', style: TextStyle(fontSize: 58)),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- 2. about you
class AboutPage extends StatelessWidget {
  const AboutPage({
    super.key,
    required this.nameController,
    required this.draft,
    required this.onChanged,
  });

  final TextEditingController nameController;
  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return OnbPage(
      title: 'A little about you',
      subtitle: 'This shapes your daily goal. It never leaves your phone.',
      children: [
        const FormLabel('What should we call you? (optional)'),
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          maxLength: 24,
          style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            counterText: '',
            hintText: 'Your name',
            hintStyle: TextStyle(color: c.textSecondary),
            filled: true,
            fillColor: c.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: c.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: c.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: c.accent, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const FormLabel('Gender'),
        GenderChooser(draft: draft, onChanged: onChanged),
        const SizedBox(height: 20),
        const FormLabel('Weight'),
        WeightPicker(draft: draft, onChanged: onChanged),
        const SizedBox(height: 14),
        OptionalAgeCard(draft: draft, onChanged: onChanged),
      ],
    );
  }
}

// ---------------------------------------------------------------- 3. your day
class LifestylePage extends StatelessWidget {
  const LifestylePage({super.key, required this.draft, required this.onChanged});

  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return OnbPage(
      title: 'What does your day look like?',
      subtitle: 'Active days and hot weather mean you need more water.',
      children: [
        const FormLabel('Activity'),
        ActivityChooser(draft: draft, onChanged: onChanged),
        const SizedBox(height: 6),
        const FormLabel('Climate'),
        ClimateChooser(draft: draft, onChanged: onChanged),
        const SizedBox(height: 20),
        GoalPreview(goalMl: draft.goalMl),
      ],
    );
  }
}

// ---------------------------------------------------------------- 4. goal
class GoalPage extends StatelessWidget {
  const GoalPage({
    super.key,
    required this.draft,
    required this.goalMl,
    required this.suggestedMl,
    required this.onStep,
    required this.onReset,
  });

  final ProfileDraft draft;
  final int goalMl;
  final int suggestedMl;
  final void Function(int delta) onStep;
  final VoidCallback onReset;

  static const int minGoal = 1000;
  static const int maxGoal = 5000;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final glasses = glassesFor(goalMl);

    final factors = WaterGoalCalculator.factors(
      gender: draft.gender,
      age: draft.ageOrNull,
      weightKg: draft.weightKg,
      activity: draft.activity,
      climate: draft.climate,
    );

    return OnbPage(
      title: 'Your daily goal',
      subtitle: WaterGoalCalculator.explain(
        goalMl: suggestedMl,
        activity: draft.activity,
        climate: draft.climate,
      ),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: c.border),
            boxShadow: c.cardShadow,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Less water',
                    onPressed: goalMl > minGoal ? () => onStep(-100) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        AnimatedCount(
                          value: goalMl,
                          duration: const Duration(milliseconds: 300),
                          style: TextStyle(
                            fontSize: 48,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: c.accent,
                          ),
                        ),
                        Text(
                          'ml per day',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'More water',
                    onPressed: goalMl < maxGoal ? () => onStep(100) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'about $glasses glasses',
                style: TextStyle(fontSize: 14, color: c.textSecondary),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: goalMl != suggestedMl
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: TextButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onReset();
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text('Back to suggested (${formatInt(suggestedMl)} ml)'),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How it was worked out',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final f in factors)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Text(f.icon, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Text(
                        f.label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          f.detail,
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 5. reminders
class RemindersPage extends StatelessWidget {
  const RemindersPage({
    super.key,
    required this.waterReminders,
    required this.medicine,
    required this.onWaterChanged,
    required this.onMedicineChanged,
  });

  final bool waterReminders;
  final bool medicine;
  final ValueChanged<bool> onWaterChanged;
  final ValueChanged<bool> onMedicineChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return OnbPage(
      title: 'Stay on track',
      subtitle: 'Choose what you would like to be reminded about.',
      children: [
        _ToggleCard(
          emoji: '💧',
          title: 'Water reminders',
          text: 'A nudge every hour. You can pick exact times later in Settings.',
          value: waterReminders,
          onChanged: onWaterChanged,
          accent: c.accent,
          soft: c.accentSoft,
        ),
        const SizedBox(height: 14),
        _ToggleCard(
          emoji: '💊',
          title: 'Medicine reminders',
          text: 'Optional. Adds a Medicine tab with a daily checklist and '
              'reminders for the medicines you add.',
          value: medicine,
          onChanged: onMedicineChanged,
          accent: c.medicine,
          soft: c.medicineSoft,
        ),
        const SizedBox(height: 14),
        Text(
          'You can change both any time in Settings. HydroFlow only reminds '
          'you; it does not give medical advice.',
          style: TextStyle(fontSize: 12.5, height: 1.4, color: c.textSecondary),
        ),
      ],
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.emoji,
    required this.title,
    required this.text,
    required this.value,
    required this.onChanged,
    required this.accent,
    required this.soft,
  });

  final String emoji;
  final String title;
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color accent;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: value ? soft : c.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: value ? accent : c.border, width: value ? 2 : 1),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: value ? c.card : soft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 26)),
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
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  style: TextStyle(fontSize: 13, height: 1.35, color: c.textSecondary),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 6. ready
class ReadyPage extends StatelessWidget {
  const ReadyPage({
    super.key,
    required this.goalMl,
    required this.waterReminders,
    required this.medicine,
  });

  final int goalMl;
  final bool waterReminders;
  final bool medicine;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    Widget row(String emoji, String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return OnbPage(
      header: const Padding(
        padding: EdgeInsets.only(top: 6, bottom: 14),
        child: Center(child: Text('🎉', style: TextStyle(fontSize: 64))),
      ),
      title: "You're all set",
      subtitle: 'Log your first glass now, or head straight to the app.',
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.border),
            boxShadow: c.cardShadow,
          ),
          child: Column(
            children: [
              row('💧', 'Daily goal', '${formatInt(goalMl)} ml'),
              Divider(height: 1, color: c.border),
              row('🔔', 'Water reminders', waterReminders ? 'On, hourly' : 'Off'),
              Divider(height: 1, color: c.border),
              row('💊', 'Medicine', medicine ? 'On' : 'Off'),
              Divider(height: 1, color: c.border),
              row('🔒', 'Privacy', 'Stays on this phone'),
            ],
          ),
        ),
      ],
    );
  }
}
