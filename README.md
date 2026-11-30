# HydroFlow

A private, ad-free hydration tracker with optional medicine reminders, for Android and iOS (Flutter).

## Features
- **Fast logging:** one tap on a drink size, with haptic feedback and an Undo bar. Hold a button to edit it.
- **Animated water glass** that fills as you drink, a celebration when you reach your goal, and a daily streak.
- **Personal goal:** a short setup (weight, activity, climate) calculates your goal. Age is optional and only used if you add it.
- **Reminders:** every hour or at times you choose.
- **Medicine reminders (optional):** switch on in setup or Settings to get a Medicine tab with a daily checklist,
  flexible times and weekdays, and reminders. Switching it off hides the tab and keeps your data.
- **Daily water fact**, 7-day chart and history, light and dark mode, reduced-motion support.
- Everything stays on the phone. No account, no ads.

## Run
```
flutter pub get
flutter run
flutter test
flutter analyze --no-fatal-infos
```
Native files (notification receivers, icon, iOS delegate) are in `native_overlay/`; see CHANGES_V2.md.

## Layout
```
lib/core        limits, colours, formatting
lib/domain      pure logic: streak, day helpers, units, over-hydration check
lib/models      Medicine
lib/providers   WaterProvider, MedicineProvider
lib/reminders   reminder planner (written and tested, not wired in yet)
lib/services    notifications, medicine on/off helper
lib/screens     home, medicine, analytics, settings, reminder settings, onboarding
lib/sheets      goal calculator, medicine add/edit, profile & goal
lib/utils       goal calculator, daily facts
lib/widgets     water hero, celebration, motion helpers, forms, drink buttons
test/           unit and widget tests
```
