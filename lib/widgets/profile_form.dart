import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../utils/water_goal_calculator.dart';
import 'motion.dart';

/// Everything the goal calculator needs, edited by the widgets below.
/// Age is optional: it is only used when [ageEnabled] is true.
class ProfileDraft {
  ProfileDraft({
    this.gender = 'other',
    this.weightKg = 70,
    this.useLbs = false,
    this.ageEnabled = false,
    this.age = 30,
    this.activity = 'moderate',
    this.climate = 'normal',
  });

  String gender; // 'female' | 'male' | 'other'
  double weightKg;
  bool useLbs;
  bool ageEnabled;
  int age;
  String activity; // 'sedentary' | 'moderate' | 'active' | 'very_active'
  String climate; // 'normal' | 'hot'

  int? get ageOrNull => ageEnabled ? age : null;

  int get goalMl => WaterGoalCalculator.calculate(
        age: ageOrNull,
        gender: gender,
        weightKg: weightKg,
        activity: activity,
        climate: climate,
      );
}

const double kMinWeightKg = 30;
const double kMaxWeightKg = 200;
const int kMinAge = 13; // optional field; we never ask for younger ages
const int kMaxAge = 100;
const double _lbPerKg = 2.20462;

/// Small uppercase-ish label above a group of options.
class FormLabel extends StatelessWidget {
  const FormLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: c.textSecondary,
        ),
      ),
    );
  }
}

/// A selectable pill/tile used across the forms.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.title,
    this.subtitle,
    this.leading,
    this.compact = false,
  });

  final bool selected;
  final VoidCallback onTap;
  final String title;
  final String? subtitle;
  final String? leading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        label: subtitle == null ? title : '$title, $subtitle',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: compact ? 12 : 14,
            ),
            decoration: BoxDecoration(
              color: selected ? c.accentSoft : c.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? c.accent : c.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
              children: [
                if (leading != null) ...[
                  Text(leading!, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                ],
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: selected ? c.accent : c.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GenderChooser extends StatelessWidget {
  const GenderChooser({super.key, required this.draft, required this.onChanged});

  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('female', 'Female'),
      ('male', 'Male'),
      ('other', 'Prefer not to say'),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final o in options)
          ChoiceTile(
            compact: true,
            selected: draft.gender == o.$1,
            title: o.$2,
            onTap: () {
              draft.gender = o.$1;
              onChanged();
            },
          ),
      ],
    );
  }
}

class WeightPicker extends StatelessWidget {
  const WeightPicker({super.key, required this.draft, required this.onChanged});

  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shown = draft.useLbs
        ? (draft.weightKg * _lbPerKg).round()
        : draft.weightKg.round();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AnimatedCount(
                value: shown,
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                draft.useLbs ? 'lb' : 'kg',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.textSecondary,
                ),
              ),
              const Spacer(),
              ChoiceTile(
                compact: true,
                selected: !draft.useLbs,
                title: 'kg',
                onTap: () {
                  draft.useLbs = false;
                  onChanged();
                },
              ),
              const SizedBox(width: 8),
              ChoiceTile(
                compact: true,
                selected: draft.useLbs,
                title: 'lb',
                onTap: () {
                  draft.useLbs = true;
                  onChanged();
                },
              ),
            ],
          ),
          Slider(
            min: kMinWeightKg,
            max: kMaxWeightKg,
            value: draft.weightKg.clamp(kMinWeightKg, kMaxWeightKg).toDouble(),
            semanticFormatterCallback: (v) => draft.useLbs
                ? '${(v * _lbPerKg).round()} pounds'
                : '${v.round()} kilograms',
            onChanged: (v) {
              draft.weightKg = v.roundToDouble();
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}

/// "Add my age (optional)": a switch that reveals a stepper.
class OptionalAgeCard extends StatelessWidget {
  const OptionalAgeCard({super.key, required this.draft, required this.onChanged});

  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add my age (optional)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Fine-tunes your goal. Stays on this phone.',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              Switch(
                value: draft.ageEnabled,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  draft.ageEnabled = v;
                  onChanged();
                },
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: draft.ageEnabled
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Younger',
                          onPressed: draft.age > kMinAge
                              ? () {
                                  draft.age--;
                                  onChanged();
                                }
                              : null,
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        SizedBox(
                          width: 110,
                          child: Text(
                            '${draft.age} years',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Older',
                          onPressed: draft.age < kMaxAge
                              ? () {
                                  draft.age++;
                                  onChanged();
                                }
                              : null,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class ActivityChooser extends StatelessWidget {
  const ActivityChooser({super.key, required this.draft, required this.onChanged});

  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('sedentary', '🪑', 'Mostly sitting', 'Desk job, little exercise'),
      ('moderate', '🚶', 'Lightly active', 'On your feet, some exercise'),
      ('active', '🏃', 'Active', 'Regular exercise most days'),
      ('very_active', '🏋️', 'Very active', 'Intense training or physical work'),
    ];

    return Column(
      children: [
        for (final o in options) ...[
          ChoiceTile(
            selected: draft.activity == o.$1,
            leading: o.$2,
            title: o.$3,
            subtitle: o.$4,
            onTap: () {
              draft.activity = o.$1;
              onChanged();
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class ClimateChooser extends StatelessWidget {
  const ClimateChooser({super.key, required this.draft, required this.onChanged});

  final ProfileDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ChoiceTile(
            selected: draft.climate == 'normal',
            leading: '🌤️',
            title: 'Mild',
            subtitle: 'Temperate',
            onTap: () {
              draft.climate = 'normal';
              onChanged();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ChoiceTile(
            selected: draft.climate == 'hot',
            leading: '☀️',
            title: 'Hot',
            subtitle: 'Hot or humid',
            onTap: () {
              draft.climate = 'hot';
              onChanged();
            },
          ),
        ),
      ],
    );
  }
}

/// "Suggested goal: 2,450 ml" that counts to its new value as options change.
class GoalPreview extends StatelessWidget {
  const GoalPreview({super.key, required this.goalMl});

  final int goalMl;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Text('💧', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Text(
            'Suggested goal',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
          const Spacer(),
          AnimatedCount(
            value: goalMl,
            suffix: ' ml',
            duration: const Duration(milliseconds: 350),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: c.accent,
            ),
          ),
        ],
      ),
    );
  }
}
