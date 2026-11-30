import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/water_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/motion.dart';
import '../../widgets/profile_form.dart';
import 'onboarding_pages.dart';

/// First-run setup: six short, animated steps. Everything is optional or has
/// a sensible default, and "Skip setup" is always one tap away on step 1.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  static const int _pageCount = 6;
  static const int _remindersPage = 4;

  final PageController _pages = PageController();
  final TextEditingController _nameController = TextEditingController();
  final ProfileDraft _draft = ProfileDraft();

  int _page = 0;
  int _goalMl = 2000;
  bool _goalEdited = false;
  bool _waterReminders = true;
  bool _medicine = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _goalMl = _draft.goalMl;
  }

  @override
  void dispose() {
    _pages.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- navigation
  void _goTo(int page) {
    FocusScope.of(context).unfocus();
    final duration = reduceMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 380);
    _pages.animateToPage(page, duration: duration, curve: Curves.easeOutCubic);
  }

  void _back() {
    if (_page > 0) _goTo(_page - 1);
  }

  Future<void> _next() async {
    HapticFeedback.lightImpact();

    if (_page == _remindersPage) {
      await _askForNotificationsIfNeeded();
      if (!mounted) return;
    }

    if (_page == _pageCount - 1) {
      await _finish();
    } else {
      _goTo(_page + 1);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------- state
  void _onDraftChanged() {
    setState(() {
      if (!_goalEdited) _goalMl = _draft.goalMl;
    });
  }

  void _stepGoal(int delta) {
    setState(() {
      _goalEdited = true;
      _goalMl = (_goalMl + delta).clamp(GoalPage.minGoal, GoalPage.maxGoal).toInt();
    });
  }

  void _resetGoal() {
    setState(() {
      _goalEdited = false;
      _goalMl = _draft.goalMl;
    });
  }

  // ---------------------------------------------------------------- permissions
  Future<void> _askForNotificationsIfNeeded() async {
    if (!_waterReminders && !_medicine) return;

    final granted = await NotificationService.requestNotificationPermission();
    if (!mounted) return;

    if (!granted) {
      setState(() => _waterReminders = false);
      _toast(
        'Notifications are blocked, so reminders stay off. You can allow '
        'them in your phone settings and turn them on in Settings.',
      );
    }
  }

  // ---------------------------------------------------------------- finish
  Future<void> _finish({bool logFirstGlass = false}) async {
    if (_finishing) return;
    setState(() => _finishing = true);

    final water = context.read<WaterProvider>();
    final name = _nameController.text.trim();

    water.setUserName(name.isEmpty ? 'Friend' : name);
    water.saveProfile(
      age: _draft.ageOrNull,
      gender: _draft.gender,
      weightKg: _draft.weightKg,
      activity: _draft.activity,
      climate: _draft.climate,
    );
    water.updateGoal(_goalMl);

    if (_waterReminders) {
      // Only switch reminders on if scheduling really worked.
      final scheduled = await NotificationService.scheduleHourlyNotification();
      water.toggleReminder(scheduled);
    } else {
      water.toggleReminder(false);
    }

    water.setMedicineEnabled(_medicine);
    if (logFirstGlass) water.addWater(250);

    // Last: this swaps the screen to the app.
    water.markOnboardingComplete();
  }

  void _skip() {
    final water = context.read<WaterProvider>();
    water.setUserName('Friend');
    water.markOnboardingComplete();
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isLast = _page == _pageCount - 1;

    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(page: _page, count: _pageCount, onBack: _back),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    WelcomePage(onSkip: _skip),
                    AboutPage(
                      nameController: _nameController,
                      draft: _draft,
                      onChanged: _onDraftChanged,
                    ),
                    LifestylePage(draft: _draft, onChanged: _onDraftChanged),
                    GoalPage(
                      draft: _draft,
                      goalMl: _goalMl,
                      suggestedMl: _draft.goalMl,
                      onStep: _stepGoal,
                      onReset: _resetGoal,
                    ),
                    RemindersPage(
                      waterReminders: _waterReminders,
                      medicine: _medicine,
                      onWaterChanged: (v) => setState(() => _waterReminders = v),
                      onMedicineChanged: (v) => setState(() => _medicine = v),
                    ),
                    ReadyPage(
                      goalMl: _goalMl,
                      waterReminders: _waterReminders,
                      medicine: _medicine,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      child: isLast
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: OutlinedButton(
                                  onPressed: _finishing
                                      ? null
                                      : () => _finish(logFirstGlass: true),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: c.accent,
                                    side: BorderSide(color: c.accent, width: 1.5),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: const Text(
                                    '💧  Log my first glass (250 ml)',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: PressScale(
                        child: FilledButton(
                          onPressed: _finishing ? null : _next,
                          style: FilledButton.styleFrom(
                            backgroundColor: c.accent,
                            foregroundColor: c.onAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              _buttonLabel(),
                              key: ValueKey(_buttonLabel()),
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _buttonLabel() {
    if (_page == 0) return 'Get started';
    if (_page == _pageCount - 1) return 'Start tracking';
    return 'Continue';
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.page, required this.count, required this.onBack});

  final int page;
  final int count;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 24, 4),
      child: Row(
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: page > 0 ? 1 : 0,
            child: IgnorePointer(
              ignoring: page == 0,
              child: IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < count; i++) ...[
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= page ? c.accent : c.border,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  if (i < count - 1) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
