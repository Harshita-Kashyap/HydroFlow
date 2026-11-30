/// General information only, not medical advice. Keep wording cautious: avoid
/// claims such as "flushes toxins" or "boosts metabolism by 30 percent".
class WaterFacts {
  static const List<Map<String, String>> facts = [
    {
      'fact': 'Water makes up roughly half to 60% of an adult\'s body weight, depending on age, sex and body composition.',
      'emoji': '💧',
      'category': 'Basics',
    },
    {
      'fact': 'About 20% of the water most adults take in comes from food; the rest comes from drinks.',
      'emoji': '🍎',
      'category': 'Food',
    },
    {
      'fact': 'Water, tea, coffee, milk and other drinks all count toward your fluid intake. Plain water is simply the easiest choice.',
      'emoji': '☕',
      'category': 'All drinks count',
    },
    {
      'fact': 'Needs vary with body size, activity, heat and health, so "8 glasses a day" is a rough guide, not a rule.',
      'emoji': '📏',
      'category': 'Not one number',
    },
    {
      'fact': 'Even mild dehydration, around 1-2% of body weight, can affect mood and concentration in some people.',
      'emoji': '🧠',
      'category': 'Focus',
    },
    {
      'fact': 'If you often get headaches on days you drink little, steady sipping through the day is an easy thing to try.',
      'emoji': '💆',
      'category': 'Headaches',
    },
    {
      'fact': 'In hot weather or during exercise you lose more water through sweat, so you may need to drink more than usual.',
      'emoji': '🌡️',
      'category': 'Heat',
    },
    {
      'fact': 'Pale yellow urine is a simple everyday sign that you are drinking enough; very dark urine often means you could drink more.',
      'emoji': '🚽',
      'category': 'Urine colour',
    },
    {
      'fact': 'Healthy kidneys can handle roughly 0.8-1 litre of water an hour, so sipping through the day beats gulping a lot at once.',
      'emoji': '🫘',
      'category': 'Pace yourself',
    },
    {
      'fact': 'You lose water all day through breathing, sweat and urine, which is why little and often works well.',
      'emoji': '🔄',
      'category': 'All day',
    },
    {
      'fact': 'If you are prone to kidney stones, doctors commonly advise drinking more fluid; ask yours how much is right for you.',
      'emoji': '🧴',
      'category': 'Kidney stones',
    },
    {
      'fact': 'Some people feel fuller after a glass of water before a meal. The effect is modest, but it costs nothing to try.',
      'emoji': '🥗',
      'category': 'Fullness',
    },
    {
      'fact': 'Choosing water instead of a sugary drink is one of the easiest ways to cut everyday calories.',
      'emoji': '🥤',
      'category': 'Swap',
    },
    {
      'fact': 'The fluid around your brain and spinal cord is mostly water and acts as a cushion.',
      'emoji': '🧊',
      'category': 'Spine and brain',
    },
    {
      'fact': 'Tears are mostly water and keep your eyes lubricated and protected.',
      'emoji': '👁️',
      'category': 'Eyes',
    },
    {
      'fact': 'For most healthy people thirst is a good guide, but older adults and anyone exercising hard in the heat may do better drinking on a schedule.',
      'emoji': '⏰',
      'category': 'Thirst',
    },
  ];

  /// Returns today's fact (rotates daily).
  static Map<String, String> todaysFact() {
    final now = DateTime.now();
    // UTC arithmetic so a daylight-saving change cannot shift the day number.
    final dayOfYear = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(now.year, 1, 1))
        .inDays;
    return facts[dayOfYear % facts.length];
  }

  /// Returns a fact by index (for manual cycling).
  static Map<String, String> factAt(int index) {
    return facts[index % facts.length];
  }

  static int get count => facts.length;
}
