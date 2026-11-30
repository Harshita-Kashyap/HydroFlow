import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_reminder_app/widgets/celebration.dart';
import 'package:water_reminder_app/widgets/motion.dart';
import 'package:water_reminder_app/widgets/water_hero.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('AnimatedCount ends on the formatted value', (tester) async {
    await tester.pumpWidget(wrap(const AnimatedCount(value: 1250)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1,250'), findsOneWidget);
  });

  testWidgets('AnimatedCount shows the value instantly with reduced motion',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(body: AnimatedCount(value: 800, suffix: ' ml')),
        ),
      ),
    );
    expect(find.text('800 ml'), findsOneWidget);
  });

  testWidgets('WaterHero shows percentage, totals and what is left',
      (tester) async {
    await tester.pumpWidget(wrap(const WaterHero(consumed: 500, goal: 2000)));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('25%'), findsOneWidget);
    expect(find.text('500 / 2,000 ml'), findsOneWidget);
    expect(find.text('1,500 ml to go'), findsOneWidget);
  });

  testWidgets('WaterHero celebrates when the goal is reached', (tester) async {
    await tester.pumpWidget(wrap(const WaterHero(consumed: 2000, goal: 2000)));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('Goal reached'), findsOneWidget);
  });

  testWidgets('WaterHero shows how far over the goal you are', (tester) async {
    await tester.pumpWidget(wrap(const WaterHero(consumed: 2300, goal: 2000)));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('+300 ml'), findsOneWidget);
  });

  testWidgets('GoalCelebration reports when it is finished', (tester) async {
    var finished = 0;
    await tester.pumpWidget(
      wrap(GoalCelebration(onFinished: () => finished++)),
    );
    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pump();

    expect(finished, 1);
  });

  testWidgets('FadeSlideIn shows its child', (tester) async {
    await tester.pumpWidget(
      wrap(const FadeSlideIn(child: Text('hello'))),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('hello'), findsOneWidget);
  });
}
