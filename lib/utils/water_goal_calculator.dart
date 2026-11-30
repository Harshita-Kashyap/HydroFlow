/// Daily water goal estimate.
/// A rule-of-thumb formula, NOT a medical guideline:
/// - Base: ~35ml per kg of body weight
/// - Adjusted for age, gender, activity level, climate
class WaterGoalCalculator {
  /// Returns recommended daily water intake in ml.
  static int calculate({
    int? age, // optional: null = not given, no age adjustment
    required String gender, // 'male' | 'female' | 'other'
    required double weightKg,
    required String activity, // 'sedentary' | 'moderate' | 'active' | 'very_active'
    required String climate, // 'normal' | 'hot'
  }) {
    // Base: 35ml per kg (general recommendation)
    double base = weightKg * 35;

    // Gender adjustment
    // Males generally need slightly more
    if (gender == 'male') {
      base *= 1.05;
    } else if (gender == 'female') {
      base *= 0.95;
    }

    // Age adjustment
    if (age != null) {
      if (age < 18) {
        base *= 0.85; // teens need slightly less per kg
      } else if (age >= 55) {
        base *= 0.92; // older adults — kidney efficiency reduces slightly
      }
    }

    // Activity level adjustment
    switch (activity) {
      case 'sedentary':
        base *= 0.90; // desk job, little movement
        break;
      case 'moderate':
        base *= 1.0; // baseline
        break;
      case 'active':
        base += 500; // adds ~500ml for regular exercise
        break;
      case 'very_active':
        base += 1000; // intense daily training
        break;
    }

    // Climate adjustment
    if (climate == 'hot') {
      base += 500; // hot/humid environment increases sweat loss
    }

    // Round to nearest 50ml and clamp to sensible range
    final rounded = (base / 50).round() * 50;
    return rounded.clamp(1200, 5000).toInt();
  }

  /// Returns a human-readable explanation of the goal.
  static String explain({
    required int goalMl,
    required String activity,
    required String climate,
  }) {
    final glasses = (goalMl / 250).round();
    final activityLabel = {
          'sedentary': 'your current activity level',
          'moderate': 'your moderate activity',
          'active': 'your active lifestyle',
          'very_active': 'your very active routine',
        }[activity] ??
        'your lifestyle';

    final climatePart =
        climate == 'hot' ? ' and the warm climate you live in' : '';

    return 'Based on $activityLabel$climatePart, '
        'a good starting point is about $goalMl ml (~$glasses glasses) per day. '
        'This is a general estimate, not medical advice.';
  }

  /// Breakdown factors for the results screen.
  static List<GoalFactor> factors({
    required String gender,
    int? age,
    required double weightKg,
    required String activity,
    required String climate,
  }) {
    return [
      GoalFactor(
        icon: '⚖️',
        label: 'Body weight',
        detail: '${weightKg.toStringAsFixed(0)} kg base',
      ),
      GoalFactor(
        icon: gender == 'male' ? '👨' : (gender == 'female' ? '👩' : '🧑'),
        label: 'Gender',
        detail: gender == 'male'
            ? 'Slightly higher need'
            : gender == 'female'
                ? 'Standard need'
                : 'Standard need',
      ),
      GoalFactor(
        icon: '🎂',
        label: 'Age',
        detail: age == null
            ? 'Not given — no adjustment'
            : age < 18
                ? 'Teen — adjusted down'
                : age >= 55
                    ? 'Mature — mild adjustment'
                    : 'Adult — no adjustment',
      ),
      GoalFactor(
        icon: _activityIcon(activity),
        label: 'Activity',
        detail: _activityDetail(activity),
      ),
      GoalFactor(
        icon: climate == 'hot' ? '🌡️' : '🌤️',
        label: 'Climate',
        detail: climate == 'hot' ? '+500ml for heat' : 'No adjustment',
      ),
    ];
  }

  static String _activityIcon(String a) {
    switch (a) {
      case 'sedentary':
        return '🪑';
      case 'moderate':
        return '🚶';
      case 'active':
        return '🏃';
      case 'very_active':
        return '🏋️';
      default:
        return '🚶';
    }
  }

  static String _activityDetail(String a) {
    switch (a) {
      case 'sedentary':
        return 'Desk-based, −10%';
      case 'moderate':
        return 'Baseline amount';
      case 'active':
        return 'Exercise daily, +500ml';
      case 'very_active':
        return 'Intense training, +1000ml';
      default:
        return 'Baseline amount';
    }
  }
}

class GoalFactor {
  final String icon;
  final String label;
  final String detail;
  const GoalFactor({
    required this.icon,
    required this.label,
    required this.detail,
  });
}
