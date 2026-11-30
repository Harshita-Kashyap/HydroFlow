import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../providers/water_provider.dart';
import '../widgets/motion.dart';
import '../widgets/profile_form.dart';

/// Lets the user recalculate their daily goal from their weight, activity,
/// climate and (optionally) age.
Future<void> showGoalCalculatorSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _GoalCalculatorSheet(),
  );
}

class _GoalCalculatorSheet extends StatefulWidget {
  const _GoalCalculatorSheet();

  @override
  State<_GoalCalculatorSheet> createState() => _GoalCalculatorSheetState();
}

class _GoalCalculatorSheetState extends State<_GoalCalculatorSheet> {
  late final ProfileDraft _draft;

  @override
  void initState() {
    super.initState();
    final water = context.read<WaterProvider>();
    _draft = ProfileDraft(
      gender: water.userGender,
      weightKg: water.userWeightKg,
      ageEnabled: water.userAge != null,
      age: water.userAge ?? 30,
      activity: water.userActivity,
      climate: water.userClimate,
    );
  }

  void _changed() => setState(() {});

  void _apply() {
    final water = context.read<WaterProvider>();
    final messenger = ScaffoldMessenger.of(context);

    water.saveProfile(
      age: _draft.ageOrNull,
      gender: _draft.gender,
      weightKg: _draft.weightKg,
      activity: _draft.activity,
      climate: _draft.climate,
    );
    final applied = water.updateGoal(_draft.goalMl);

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('Daily goal updated to $applied ml')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.border,
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Goal calculator',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A general estimate from a few details. Everything stays on this phone.',
                style: TextStyle(fontSize: 14, color: c.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              const FormLabel('Gender'),
              GenderChooser(draft: _draft, onChanged: _changed),
              const SizedBox(height: 18),
              const FormLabel('Weight'),
              WeightPicker(draft: _draft, onChanged: _changed),
              const SizedBox(height: 14),
              OptionalAgeCard(draft: _draft, onChanged: _changed),
              const SizedBox(height: 18),
              const FormLabel('Activity'),
              ActivityChooser(draft: _draft, onChanged: _changed),
              const SizedBox(height: 8),
              const FormLabel('Climate'),
              ClimateChooser(draft: _draft, onChanged: _changed),
              const SizedBox(height: 20),
              GoalPreview(goalMl: _draft.goalMl),
              const SizedBox(height: 10),
              Text(
                'Not medical advice. If a clinician has told you to limit fluids, follow that advice.',
                style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: PressScale(
                  child: FilledButton(
                    onPressed: _apply,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: const Text(
                      'Use this goal',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
