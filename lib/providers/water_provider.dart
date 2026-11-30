import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../core/constants.dart';
import '../domain/day_utils.dart';
import '../domain/streak.dart';

/// Keeps at most [kMaxEmojiRunes] code points; falls back to a droplet.
String _cleanEmoji(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return "💧";
  return String.fromCharCodes(trimmed.runes.take(kMaxEmojiRunes));
}

class WaterProvider extends ChangeNotifier {
  final Box box;
  final DateTime Function() _now;
  Timer? _midnightTimer;

  /// Local calendar day ('yyyy-MM-dd') that [consumed] belongs to.
  late String _currentDay;

  /// Days that met their goal. Past days keep the goal they were judged
  /// against; today is always re-evaluated against the current goal.
  Set<String> _goalMetDays = {};

  int goal = 2000;
  int consumed = 0;
  int lastAddedAmount = 0;

  bool reminderOn = false;
  late DateTime lastDrinkTime;

  /// Consecutive goal days ending today or yesterday (computed, never stale).
  int get streak => currentStreak(_goalMetDays, _now());

  String userName = "User";

  // Onboarding (Phase 5)
  bool hasCompletedOnboarding = false;

  // Profile collected in onboarding. Age is optional: null means "not given",
  // and the goal calculator then makes no age adjustment.
  int? userAge;
  String userGender = 'male';
  double userWeightKg = 70;
  String userActivity = 'moderate';
  String userClimate = 'normal';

  // Optional medicine reminders (the Medicine tab only shows when this is on)
  bool medicineEnabled = false;

  // Day key on which the "goal reached" celebration was last shown
  String _celebratedDay = '';

  String reminderMode = "hourly";
  List<String> customTimes = [];

  bool isDarkMode = false;

  List<Map<String, dynamic>> waterContainers = [
    {
      "emoji": "🥛",
      "label": "Glass",
      "subtitle": "Standard",
      "amount": 250,
    },
    {
      "emoji": "☕",
      "label": "Cup",
      "subtitle": "Small drink",
      "amount": 150,
    },
    {
      "emoji": "🧴",
      "label": "Bottle",
      "subtitle": "Large drink",
      "amount": 500,
    },
  ];

  /// [box], [now] and [autoScheduleMidnightCheck] exist so tests can inject a
  /// temporary box and a fake clock; the app uses the defaults.
  WaterProvider({
    Box? box,
    DateTime Function()? now,
    bool autoScheduleMidnightCheck = true,
  })  : box = box ?? Hive.box('waterBox'),
        _now = now ?? DateTime.now {
    lastDrinkTime = _now();
    loadData();
    if (autoScheduleMidnightCheck) _scheduleMidnightCheck();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    super.dispose();
  }

  /// Fires just after midnight while the app is in the foreground. Background
  /// and resume cases are covered by [refreshDayIfNeeded] (BUG-03).
  void _scheduleMidnightCheck() {
    _midnightTimer?.cancel();
    final now = _now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      () {
        refreshDayIfNeeded();
        _scheduleMidnightCheck();
      },
    );
  }

  void loadData() {
    final String today = dayKey(_now());
    _currentDay = today;
    final String lastDate = box.get('date', defaultValue: "");

    reminderOn = box.get('reminder', defaultValue: false);
    userName = box.get("userName", defaultValue: "User");

    // People who used the app before onboarding existed (they have a saved
    // name or drink history) skip it instead of being asked again.
    final looksLikeExistingUser = box.containsKey('userName') ||
        box.keys.any((k) => k.toString().startsWith('history_'));
    hasCompletedOnboarding =
        box.get('onboardingComplete', defaultValue: looksLikeExistingUser);
    if (!box.containsKey('onboardingComplete')) {
      box.put('onboardingComplete', looksLikeExistingUser);
    }

    final storedAge = box.get('userAge');
    userAge = storedAge is int ? storedAge : null;
    medicineEnabled = box.get('medicineEnabled', defaultValue: false) as bool;
    _celebratedDay = box.get('celebratedDay', defaultValue: '') as String;
    userGender = box.get('userGender', defaultValue: 'male');
    userWeightKg = (box.get('userWeightKg', defaultValue: 70.0) as num).toDouble();
    userActivity = box.get('userActivity', defaultValue: 'moderate');
    userClimate = box.get('userClimate', defaultValue: 'normal');
    goal = box.get("goal", defaultValue: 2000);
    isDarkMode = box.get('isDarkMode', defaultValue: false);

    if (today != lastDate) {
      consumed = 0;
      box.put('date', today);
      box.put('consumed', 0);
    } else {
      consumed = box.get('consumed', defaultValue: 0);
    }

    _loadGoalMetDays();

    reminderMode = box.get("reminderMode", defaultValue: "hourly");
    customTimes = List<String>.from(
      box.get("customTimes", defaultValue: []),
    );

    final savedContainers = box.get("waterContainers");

    if (savedContainers != null && savedContainers is List) {
      waterContainers = savedContainers.map((item) {
        final map = Map<String, dynamic>.from(item);
        return {
          "emoji": map["emoji"] ?? "💧",
          "label": map["label"] ?? "Custom",
          "subtitle": map["subtitle"] ?? "Custom size",
          "amount": map["amount"] ?? 250,
        };
      }).toList();
    }
  }

  /// Local calendar day ('yyyy-MM-dd') the app currently treats as today.
  String get todayKey => _currentDay;

  /// True once the "goal reached" celebration was shown for today.
  bool get goalCelebratedToday => _celebratedDay == _currentDay;

  /// Remembers that today's celebration was shown. Does not rebuild screens.
  void markGoalCelebrated() {
    _celebratedDay = _currentDay;
    box.put('celebratedDay', _celebratedDay);
  }

  void setMedicineEnabled(bool value) {
    medicineEnabled = value;
    box.put('medicineEnabled', value);
    notifyListeners();
  }

  void markOnboardingComplete() {
    hasCompletedOnboarding = true;
    box.put('onboardingComplete', true);
    notifyListeners();
  }

  void saveProfile({
    int? age,
    required String gender,
    required double weightKg,
    required String activity,
    required String climate,
  }) {
    userAge = age;
    userGender = gender;
    userWeightKg = weightKg;
    userActivity = activity;
    userClimate = climate;
    if (age == null) {
      box.delete('userAge');
    } else {
      box.put('userAge', age);
    }
    box.put('userGender', gender);
    box.put('userWeightKg', weightKg);
    box.put('userActivity', activity);
    box.put('userClimate', climate);
    notifyListeners();
  }

  void setUserName(String name) {
    userName = name;
    box.put("userName", name);
    notifyListeners();
  }

  void updateUserName(String name) {
    userName = name;
    box.put("userName", name);
    notifyListeners();
  }

  /// Applies [newGoal] clamped to the allowed range and returns the value used.
  int updateGoal(int newGoal) {
    goal = newGoal.clamp(kMinGoalMl, kMaxGoalMl).toInt();
    box.put("goal", goal);
    _syncTodayMet();
    notifyListeners();
    return goal;
  }

  /// Loads the set of goal-met days. On the first run of this version it is
  /// rebuilt from saved history using the current goal (best data available).
  void _loadGoalMetDays() {
    final stored = box.get('goalMetDays');
    if (stored is List) {
      _goalMetDays = stored.map((e) => e.toString()).toSet();
    } else {
      _goalMetDays = {
        for (final e in getHistoryMap().entries)
          if (goal > 0 && e.value >= goal) e.key,
      };
      box.put('goalMetDays', _goalMetDays.toList());
    }
    _syncTodayMet();
  }

  /// Today's flag always follows the live total and goal, so undo, reset and
  /// goal changes can never leave the streak stale.
  void _syncTodayMet() {
    final met = goal > 0 && consumed >= goal;
    final changed =
        met ? _goalMetDays.add(_currentDay) : _goalMetDays.remove(_currentDay);
    if (changed) box.put('goalMetDays', _goalMetDays.toList());
  }

  /// Whether the day [day] ('yyyy-MM-dd') with total [value] met its goal.
  /// Past days use the goal in force at the time, not today's goal (BUG-04).
  bool wasGoalMet(String day, int value) {
    if (day == _currentDay) return goal > 0 && value >= goal;
    return _goalMetDays.contains(day);
  }

  /// Starts a new day if the calendar date changed since [consumed] was last
  /// updated. Safe to call often (app resume, midnight timer, every write).
  bool refreshDayIfNeeded() {
    final today = dayKey(_now());
    if (today == _currentDay) return false;

    _currentDay = today;
    consumed = 0;
    lastAddedAmount = 0;
    box.put('date', today);
    box.put('consumed', 0);
    _syncTodayMet();
    notifyListeners();
    return true;
  }

  void addWater(int amount) {
    if (amount <= 0) return;

    refreshDayIfNeeded();

    consumed += amount;
    lastAddedAmount = amount;
    lastDrinkTime = _now();

    _syncTodayMet();
    saveData();
    notifyListeners();
  }

  void undoLastAdd() {
    refreshDayIfNeeded();
    if (lastAddedAmount <= 0) return;

    consumed -= lastAddedAmount;

    if (consumed < 0) {
      consumed = 0;
    }

    lastAddedAmount = 0;
    _syncTodayMet();
    saveData();
    notifyListeners();
  }

  void resetToday() {
    refreshDayIfNeeded();
    consumed = 0;
    lastAddedAmount = 0;
    _syncTodayMet();
    saveData();
    notifyListeners();
  }

  void saveData() {
    box.put('consumed', consumed);
    box.put('goal', goal);
    box.put('date', _currentDay);
    box.put('history_$_currentDay', consumed);
  }

  void toggleReminder(bool value) {
    reminderOn = value;
    box.put('reminder', value);
    notifyListeners();
  }

  void setReminderMode(String mode) {
    reminderMode = mode;
    box.put("reminderMode", mode);
    notifyListeners();
  }

  void setCustomTimes(List<String> times) {
    customTimes = times;
    box.put("customTimes", times);
    notifyListeners();
  }

  void toggleDarkMode(bool value) {
    isDarkMode = value;
    box.put('isDarkMode', value);
    notifyListeners();
  }

  void addWaterContainer({
    required String emoji,
    required String label,
    required String subtitle,
    required int amount,
  }) {
    if (label.trim().isEmpty || amount <= 0) return;

    waterContainers.add({
      "emoji": _cleanEmoji(emoji),
      "label": label.trim(),
      "subtitle": subtitle.trim().isEmpty ? "Custom size" : subtitle.trim(),
      "amount": amount.clamp(kMinContainerMl, kMaxContainerMl).toInt(),
    });

    box.put("waterContainers", waterContainers);
    notifyListeners();
  }

  void updateWaterContainer({
    required int index,
    required String emoji,
    required String label,
    required String subtitle,
    required int amount,
  }) {
    if (index < 0 || index >= waterContainers.length) return;
    if (label.trim().isEmpty || amount <= 0) return;

    waterContainers[index] = {
      "emoji": _cleanEmoji(emoji),
      "label": label.trim(),
      "subtitle": subtitle.trim().isEmpty ? "Custom size" : subtitle.trim(),
      "amount": amount.clamp(kMinContainerMl, kMaxContainerMl).toInt(),
    };

    box.put("waterContainers", waterContainers);
    notifyListeners();
  }

  void deleteWaterContainer(int index) {
    if (index < 0 || index >= waterContainers.length) return;

    waterContainers.removeAt(index);
    box.put("waterContainers", waterContainers);
    notifyListeners();
  }

  void resetWaterContainers() {
    waterContainers = [
      {
        "emoji": "🥛",
        "label": "Glass",
        "subtitle": "Standard",
        "amount": 250,
      },
      {
        "emoji": "☕",
        "label": "Cup",
        "subtitle": "Small drink",
        "amount": 150,
      },
      {
        "emoji": "🧴",
        "label": "Bottle",
        "subtitle": "Large drink",
        "amount": 500,
      },
    ];

    box.put("waterContainers", waterContainers);
    notifyListeners();
  }

  double get progress => goal <= 0 ? 0 : consumed / goal;

  bool shouldSendReminder() {
    if (consumed >= goal) return false;

    final now = _now();
    final diff = now.difference(lastDrinkTime).inMinutes;

    if (diff > 60) return true;
    if (diff > 30 && consumed < goal * 0.5) return true;

    return false;
  }

  String getSmartMessage() {
    final remaining = goal - consumed;

    if (remaining > 0) {
      int glassesLeft = (remaining / 250).ceil();
      return "$glassesLeft glasses left to reach your goal 💧";
    }

    if (consumed == goal) {
      return "Goal completed 🎉 Great job!";
    }

    return "You are ${consumed - goal}ml above your goal 🔥";
  }

  Map<String, int> getHistoryMap() {
    final Map<String, int> history = {};

    for (final key in box.keys) {
      if (key.toString().startsWith('history_')) {
        final date = key.toString().replaceFirst('history_', '');
        final value = box.get(key, defaultValue: 0);

        if (value is int) {
          history[date] = value;
        }
      }
    }

    return history;
  }

  List<MapEntry<String, int>> getSortedHistoryEntries() {
    final history = getHistoryMap().entries.toList();
    history.sort((a, b) => b.key.compareTo(a.key));
    return history;
  }

  double getAverageIntake() {
    final history = getHistoryMap();
    if (history.isEmpty) return 0;

    final total = history.values.fold<int>(0, (sum, item) => sum + item);
    return total / history.length;
  }

  MapEntry<String, int>? getBestDay() {
    final history = getHistoryMap();
    if (history.isEmpty) return null;

    final entries = history.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.first;
  }

  int getTrackedDaysCount() {
    return getHistoryMap().length;
  }

  List<MapEntry<String, int>> getLast7DaysHistory() {
    final Map<String, int> history = getHistoryMap();
    final now = _now();

    final List<MapEntry<String, int>> result = [];

    for (int i = 6; i >= 0; i--) {
      final key = dayKey(DateTime(now.year, now.month, now.day - i));
      result.add(MapEntry(key, history[key] ?? 0));
    }

    return result;
  }

  int getWeeklyTotal() {
    return getLast7DaysHistory().fold<int>(0, (sum, e) => sum + e.value);
  }

  double getWeeklyAverage() {
    final data = getLast7DaysHistory();
    if (data.isEmpty) return 0;

    final total = data.fold<int>(0, (sum, e) => sum + e.value);
    return total / data.length;
  }

  int getWeeklyGoalHitCount() {
    return getLast7DaysHistory()
        .where((e) => wasGoalMet(e.key, e.value))
        .length;
  }

  List<Map<String, String>> getUnlockedBadges() {
    final badges = <Map<String, String>>[];

    if (streak >= 1) {
      badges.add({
        "title": "Getting Started",
        "subtitle": "Completed your first hydration day",
        "emoji": "💧",
      });
    }

    if (streak >= 3) {
      badges.add({
        "title": "3-Day Streak",
        "subtitle": "Stayed consistent for 3 days",
        "emoji": "🔥",
      });
    }

    if (streak >= 7) {
      badges.add({
        "title": "7-Day Warrior",
        "subtitle": "Maintained a 7 day streak",
        "emoji": "🏅",
      });
    }

    if (streak >= 14) {
      badges.add({
        "title": "Habit Builder",
        "subtitle": "You are building a real habit",
        "emoji": "🚀",
      });
    }

    if (streak >= 30) {
      badges.add({
        "title": "Hydration Master",
        "subtitle": "30 day streak achieved",
        "emoji": "👑",
      });
    }

    if (getTrackedDaysCount() >= 7) {
      badges.add({
        "title": "Week Tracker",
        "subtitle": "Tracked water for 7 days",
        "emoji": "📅",
      });
    }

    if (getTrackedDaysCount() >= 30) {
      badges.add({
        "title": "Monthly Tracker",
        "subtitle": "Tracked hydration for 30 days",
        "emoji": "🗓️",
      });
    }

    final bestDay = getBestDay();
    if (bestDay != null && bestDay.value >= goal) {
      badges.add({
        "title": "Goal Crusher",
        "subtitle": "Reached or crossed your daily goal",
        "emoji": "🎯",
      });
    }

    return badges;
  }

  List<Map<String, String>> getUpcomingBadges() {
    final upcoming = <Map<String, String>>[];

    if (streak < 3) {
      upcoming.add({
        "title": "3-Day Streak",
        "subtitle": "Keep going to unlock this badge",
        "emoji": "🔥",
      });
    } else if (streak < 7) {
      upcoming.add({
        "title": "7-Day Warrior",
        "subtitle": "Stay consistent to unlock this badge",
        "emoji": "🏅",
      });
    } else if (streak < 14) {
      upcoming.add({
        "title": "Habit Builder",
        "subtitle": "Almost there, keep going",
        "emoji": "🚀",
      });
    } else if (streak < 30) {
      upcoming.add({
        "title": "Hydration Master",
        "subtitle": "Reach 30 days to unlock",
        "emoji": "👑",
      });
    }

    return upcoming;
  }
}