# HydroFlow v2: what changed

Nothing here was compiled or run (no Flutter toolchain in my environment). `flutter analyze` and `flutter test`
are the real check; expect a few small fixes on first compile.

## Your decisions, implemented
1. **Medicine reminders are the user's choice.** A toggle in setup (step 5) and in Settings. Off by default.
   When on, a Medicine tab appears. Turning it off hides the tab and cancels reminders but keeps the data.
2. **The app no longer asks for age.** The old mandatory age slider is gone. "Add my age (optional)" is a switch on
   the About-you step and in the Goal calculator; ages below 13 are not offered. Without age the goal simply has no age adjustment.
3. **Easy, efficient, animated, polished:** see below.

## Workflow (fewer steps)
- **Setup is 6 short steps** (was 8) with "Skip setup" on step 1. Name is optional, goal preview updates live, the last
  step offers "Log my first glass". Reminder permission is asked once, only if you switched a reminder on.
- **Home:** greeting + streak, then the water glass, then Quick add directly underneath (no scrolling), then the next
  medicine (if enabled) and the daily fact. Reset moved to the top-right menu; Undo is a bar after each add.
- **Medicine on the home screen:** "Next: <name> at 8:00 AM" with a one-tap "Taken".
- **Settings:** new Goal calculator and Medicine switch.

## Animation and feel
- Animated glass with waves and bubbles, level and percentage count up when you drink.
- Confetti once per day when the goal is reached, with a stronger haptic.
- Staggered entrances on every screen, press-in feedback on buttons, animated tab switching, animated onboarding
  progress, check marks that pop in the medicine checklist, smooth switch from setup to the app.
- Light haptics on add, selection and tab changes.
- Every animation switches off when the phone's "reduce motion" setting is on.
- Accessible colours: secondary text raised to at least 4.5:1 contrast (the old light grey was 3.5:1), screen-reader
  labels on the hero, drink buttons and medicine checklist.

## Medicine feature (details)
- Add a medicine: name, optional dose/note, up to 8 times a day, every day or chosen weekdays.
- Daily checklist grouped Morning / Afternoon / Evening / Night; tap to tick, long-press to edit; Taken / Overdue / Upcoming.
- Reminders use their own notification channel (can be muted separately). Inexact alarms: they can arrive a few
  minutes late. Reminders are re-registered at app start (timezone / daylight saving).
- Wording on the screen: HydroFlow only reminds; it does not give medical advice.

## Also changed
- Removed the 30-minute in-app "smart reminder" timer (it only ran while the app was open; the tested reminder planner
  will replace it).
- `OnboardingController` and the Phase 5 screens were replaced by `onboarding_flow.dart` / `onboarding_pages.dart`.
- New files: `core/app_colors.dart`, `core/format.dart`, `widgets/{motion,water_hero,celebration,profile_form,medicine_widgets}.dart`,
  `models/medicine.dart`, `providers/medicine_provider.dart`, `screens/medicine_screen.dart`,
  `sheets/{goal_calculator_sheet,medicine_sheet}.dart`, `services/medicine_feature.dart`.
- 106 tests (logic, providers, widgets).

## Apply
1. Back up (or `git commit`) your project.
2. Replace your `lib/`, `test/` and `pubspec.yaml` with these; keep your own `android/` and `ios/`, then copy the
   files from `native_overlay/` over the matching ones (manifest, icon, keep.xml, AppDelegate.swift, Info.plist).
3. `flutter clean`, `flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test`.
4. Fresh install: you see the setup. Existing data: straight to the app.

## Try this on a phone
- Setup: skip a step's optional parts; turn Medicine on; check the permission prompt appears once.
- Add a medicine due in 2 minutes; close the app; confirm the reminder and the Taken flow.
- Log drinks until the goal: celebration, streak. Undo from the bar.
- Turn on "Reduce motion" (Android: Remove animations) and confirm the app still looks right.
- Dark mode on every screen. Text size at the largest setting.

## Still open
- Play Console: target audience (suggest 13+ or adults) and the health-apps declaration (medicine reminders).
- Analytics and Settings screens still use the older look; restyling them is the next UI task.
- Reminders are still hourly around the clock until the reminder planner is connected (quiet hours, pace-aware).
- Poppins font is requested but no font files are bundled.
- Medicine v2 ideas: "Taken / Snooze" buttons on the notification, adherence history, refill reminders.
