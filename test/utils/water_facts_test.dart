import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/utils/water_facts.dart';

void main() {
  test('every fact has text, emoji and category', () {
    expect(WaterFacts.count, greaterThanOrEqualTo(10));
    for (final f in WaterFacts.facts) {
      expect(f['fact'], isNotEmpty);
      expect(f['emoji'], isNotEmpty);
      expect(f['category'], isNotEmpty);
    }
  });

  test('today\'s fact is one of the list', () {
    expect(WaterFacts.facts, contains(WaterFacts.todaysFact()));
  });

  test('factAt wraps around, including negative indexes', () {
    expect(WaterFacts.factAt(WaterFacts.count), WaterFacts.factAt(0));
    expect(WaterFacts.factAt(-1), WaterFacts.factAt(WaterFacts.count - 1));
  });

  test('no unsupported health claims creep back in', () {
    const banned = ['toxin', 'detox', 'boosts your metabolism', 'by up to 30'];
    for (final f in WaterFacts.facts) {
      final text = f['fact']!.toLowerCase();
      for (final phrase in banned) {
        expect(text.contains(phrase), isFalse, reason: '"$phrase" in: $text');
      }
    }
  });
}
