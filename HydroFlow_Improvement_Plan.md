# HydroFlow: Critical Review, Market Research & Improvement Plan

**Project:** `water_reminder_app` (Flutter, in-app title "HydroFlow")  
**Reviewed:** 8 Nov 2026 · all 15 Dart files in `lib/`, `pubspec.yaml`, config files  
**Companion file:** `HydroFlow_Tracker.xlsx` (same item IDs; use it to track status)

> **How to use this document.** Sections 1-2 are the critique, 3-4 the research, 5-7 the plan (positioning, spec, technical blueprint), 8-9 the roadmap and QA, and section 10 is the complete backlog (88 items: 5 x P0, 33 x P1, 33 x P2, 17 x P3; about 552 h if everything is done). Every actionable item has an ID like `BUG-02`; the tracker uses the same IDs.

---

## 0. Summary

**Verdict.** HydroFlow is a tidy, good-looking first version: consistent rounded-card style, working core loop (tap a size, see progress), dark mode, editable drink sizes, custom reminder times and a 7-day chart. But for an app whose promise is *reminding* you, the reminders are the weakest part, two pieces of core logic (streak, midnight rollover) are wrong, and the data model (daily totals only) blocks almost every feature that makes competitors feel premium.

**The 7 things to fix first**

| # | Problem | ID |
|---|---|---|
| 1 | Custom-time reminders probably fire at the wrong hour: the local timezone is never set (defaults to UTC) | BUG-01 |
| 2 | Streak maths is broken (24-hour blocks, wrong first-day default, never decays, undo ignored) | BUG-02 |
| 3 | The day never rolls over if the app stays alive past midnight; yesterday's total is saved under today | BUG-03 |
| 4 | "Smart reminders" run on an in-app timer, so they never fire when the app is closed | BUG-06 |
| 5 | Manifest is missing the boot permission and scheduled-notification receivers; settings also save as "ON" even when nothing is scheduled | BUG-18, BUG-07 |
| 6 | Only daily totals are stored: no edit, no timestamps, no real undo, no insights | FEAT-01 |
| 7 | No tests, a 380-line "god" provider and 179 hard-coded colours make every change risky | ARC-02, ARC-04, UX-08 |

**The 5 biggest opportunities** (what competitors users complain about, and you can do better)

1. **Reminders that know when to stay quiet**: quiet hours, pace-aware, stop at goal, back off when ignored.
2. **One-tap logging from anywhere**: notification buttons, home/lock-screen widgets, shortcuts.
3. **A goal that explains itself**: evidence-based, adjustable, with an over-hydration guardrail.
4. **Forgiving habit design**: streak freeze and a weekly consistency score instead of all-or-nothing.
5. **Private, ad-free, honest**: offline-first, export your data, no dark patterns. Many apps in this category are criticised for ads and paywalls.

---

## 1. What the app is today

| Area | Current state |
|---|---|
| Size | about 3.7k lines of Dart in 15 files; no `test/` folder |
| State | one `ChangeNotifier` (`WaterProvider`) + `provider` |
| Storage | `hive` 2.2.3 key-value box; daily totals under `history_YYYY-MM-DD` |
| Screens | Home, Analytics/History, Settings, Reminder Settings, Profile & Goal sheet, name dialog |
| Logging | 3 default containers (Glass 250, Cup 150, Bottle 500), editable by long-press, custom ones can be added; everything counts as water |
| Reminders | `flutter_local_notifications`: hourly (`periodicallyShow`) or specific times (`zonedSchedule`) |
| Gamification | streak counter and motivational lines; badge logic exists but is never displayed |
| Look | Material, light/dark toggle, blue gradient hero card, rounded cards, emoji icons |

**Worth keeping**
- A coherent visual language (rounded cards, one hero card, soft shadows).
- Long-press to edit containers is a good power-user shortcut.
- Custom reminder times with a time picker and 12/24-hour awareness.
- Reasonable folder structure (`screens/`, `widgets/`, `services/`, `providers/`).
- Readable, commented code with sensible naming: this is easy to refactor.

---

## 2. Critical review

### 2.1 Ship-stoppers (P0)

**BUG-01 · Reminders in the wrong timezone.** `notification_service.dart` calls `tz.initializeTimeZones()` but never `tz.setLocalLocation(...)`. The plugin's documented setup includes setting the local location; without it `tz.local` falls back to UTC. A user in UTC+5:30 who picks 08:30 would be reminded at 14:00. This is the single most damaging bug for a reminder app. *Verify first:* print `tz.local.name` and schedule a test 1 minute ahead.

**BUG-02 · Streak logic.** The relevant code:

```dart
final difference = now.difference(lastActiveDate!).inDays;   // 24-hour blocks, not calendar days
if (difference == 1) streak += 1; else if (difference > 1) streak = 1;
```

Four consequences:
1. Hit your goal at 9 pm Monday and 6 pm Tuesday: the gap is 21 h, `inDays` is 0, **the streak does not grow**.
2. `lastActiveDate` defaults to *now* on first launch, so the very first goal day yields a difference of 0 and the streak stays at **0**.
3. The streak only changes when the goal is hit, so after missed days the screen still shows the old number.
4. Undoing below the goal leaves the streak and `lastActiveDate` as they were.

**BUG-03 · Midnight rollover.** The daily reset is in `loadData()`, called once when the provider is created. If Android keeps the process alive overnight, `consumed` carries over; the next `saveData()` writes yesterday's total to today's key. History, averages and the streak then disagree with reality.

### 2.2 Correctness and data integrity (P1/P2)

| ID | Finding |
|---|---|
| BUG-04 | Past days are judged against the *current* goal; edit the goal and history changes |
| BUG-05 | Days with no logging have no record, so the all-time average is inflated |
| BUG-12 | No bounds: goal 1 ml or 99,999 ml accepted; emoji field takes any text |
| BUG-13 | Undo remembers one amount in memory only; there is no way to fix an older entry |
| BUG-14 | "Glasses left" assumes 250 ml; three overlapping text lines on Home; streak card copy wrong after goal met |
| BUG-11 | Onboarding keyed on the name being the string `"User"`; non-dismissible dialog before any value |
| BUG-15/16 | Dead badge code, duplicate methods, deprecated `withOpacity`/`primarySwatch`, template README and pubspec description |

### 2.3 Reminders: the core promise

| Issue | Why it matters | ID |
|---|---|---|
| Timezone never set | Wrong delivery time | BUG-01 |
| "Smart" logic is a foreground `Timer` | Never runs when the app is closed; fires while the user is looking at the app | BUG-06 |
| Hourly mode has no quiet hours | Reminders at night: a leading complaint in this category | REM-01 |
| Reminders keep coming after the goal is met | Annoying; teaches users to switch them off | REM-02 |
| Exact-alarm permission requested for simple reminders | Extra friction; Google Play restricts who may use exact alarms | BUG-08 |
| Settings saved before permission/validation | Looks enabled while doing nothing | BUG-07 |
| Manifest lacks boot permission and plugin receivers; notification icon is the colour launcher icon | Scheduled reminders may not display or survive reboot; ugly status-bar icon | BUG-18, BUG-19 |
| One fixed message, no actions, empty tap handler | Misses the chance to log in one tap | REM-03, REM-06 |
| iOS permission prompt (plugin default at init) appears at first launch, before any value is shown | Lower opt-in rate; verify and move to onboarding | REM-04 |

### 2.4 UX / UI critique

- **Hierarchy.** Home stacks greeting, streak card, two text lines, hero card, Undo/Reset, then "Add Water". On a typical phone the main action is near or below the fold (UX-02).
- **Redundancy.** "X ml left", "N glasses left" and the motivation line say nearly the same thing (BUG-14).
- **Destructive control.** "Reset Today" sits beside Undo with equal weight (UX-04).
- **History.** Hand-built 7-day bars, then an unbounded list of every day; no month view, no goal line, no day detail (UX-06).
- **Accessibility.** I measured white text on the hero gradient at **2.5:1** (start colour) and **1.7:1** (end colour); WCAG AA needs 4.5:1 for body text and 3:1 for large text. Secondary grey on the light background is about 3.3:1. Emoji-only buttons need semantic labels (UX-09).
- **Consistency.** 179 colour literals and 56 `isDark ?` ternaries mean every screen styles itself, which is how the white bottom bar in dark mode slipped through (BUG-09, UX-08).
- **Typography.** Poppins is requested but not bundled (BUG-10).
- **First run.** Name popup before value; no goal setup, no units, no permission explanation (UX-01).
- **Feel.** No haptics, no sound, no celebration, no fill animation beyond the ring (UX-03).

### 2.5 Architecture and code quality

| Metric | Value | Action |
|---|---|---|
| `WaterProvider` | about 380 lines: persistence + rules + stats + badges + copy | ARC-02 |
| Models | `List<Map<String, dynamic>>` and magic strings (`"hourly"`, `"custom"`) | ARC-01 |
| Storage | original `hive` package, not maintained for years; `hive_ce` is the maintained drop-in | ARC-03 |
| Tests / CI | none | ARC-04 |
| Date logic | `DateTime.now()` scattered through the code; not testable | ARC-05 |
| Hard-coded colours | 179 literals, 56 dark-mode ternaries | UX-08 |
| Large files | analytics screen and drink-buttons widget are about 20 KB each | ARC-09 |

### 2.6 Native configuration audit

Android files supplied and audited (8 Nov 2026); iOS files are minimal.

| Check | Result |
|---|---|
| `POST_NOTIFICATIONS` declared | Yes |
| Exact-alarm permission | `SCHEDULE_EXACT_ALARM` only (not `USE_EXACT_ALARM`): matches the current code, but see BUG-08 for why to drop it |
| `RECEIVE_BOOT_COMPLETED` + plugin `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver` | **Missing**: scheduled reminders may not show and are lost after reboot (BUG-18) |
| Notification small icon | **Launcher icon used**; no monochrome drawable exists (BUG-19) |
| Core library desugaring | Enabled, `desugar_jdk_libs` 2.1.4: fine |
| Java/Kotlin 17, SDK versions from Flutter defaults | Fine |
| `applicationId` / release signing / label | `com.example...`, debug-signed release, label `water_reminder_app` (REL-07) |
| iOS | Template-level `Info.plist` and `AppDelegate`; no `Podfile` or entitlements, so probably never built. No plist keys are needed for local notifications. Check foreground-notification delegate and permission timing when you first run on an iPhone (BUG-17, REM-04) |

**Manifest fix (BUG-18).** Add above `<application>`:

```xml
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

and inside `<application>`:

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter>
    <action android:name="android.intent.action.BOOT_COMPLETED"/>
    <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
    <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
    <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
  </intent-filter>
</receiver>
```

Compare with the README of the exact plugin version you installed before shipping. Test: schedule a reminder 2 minutes ahead, close the app, wait; then reboot and confirm it is still pending.

---

## 3. Market research

> **Source quality note.** Store listings and the Duolingo blog are primary. Some figures come from aggregator or AI-generated review summaries (marked ▲); treat those as directional, not exact. All sources are listed in section 11.

### 3.1 The landscape

| App | What it does well | Where users push back | Business model |
|---|---|---|---|
| **WaterMinder** (Funn Media, since 2013) | Cross-platform, standalone Apple Watch app, multiple home and lock-screen widgets, challenges, share progress with friends, stats and insights, Siri, HealthKit, tracks other drinks; accessibility features declared (VoiceOver, larger text, differentiate without colour) | Reviews cite more ads, sync problems and subscription pressure▲; one reviewer could not delete or reset history and wanted "mute until tomorrow" | Free + in-app purchases: yearly Premium, monthly, one-time option, "remove ads", tip jar |
| **Waterllama** (App Store Award winner 2022, Apple Design Award finalist) | Delight: collectible characters, 9 challenges, 40+ drinks, create custom drinks (name, icon, colour, size, hydration factor), edit history, change glass size, calendar, widgets, watch app, goal from weight/activity/weather, confetti, shareable daily summary | Paywall feels heavy for "just a water app"; collectibles and challenges can overwhelm new users; barcode scanning requested | Free + monthly / annual / one-time purchase |
| **Plant Nanny** (original from Fourdesire; Plant Nanny² by Sparkful) | Each glass waters a virtual plant: strong emotional hook; the original reached 10M installs; later update lets you resume after missed days instead of starting over | Reports of lost progress or growth resets after switching apps or updating▲ | Free + subscription for extra plants, personalised reminders, challenges |
| **Ad-supported generics** (Drink Water Reminder, Aqualert and similar) | Fast to start; basic reminders and stats | Heavy ads (some reported before or over the logging button), reminders judged too frequent, hard to see history beyond a percentage, aggressive paywalls | Ads + ad-removal purchase |
| **Minimalist trackers** (single-tap loggers) | Fast, calm, no clutter | Little personalisation; some still have ad banners over buttons▲ | Free/ads |

### 3.2 Patterns across all of them

**What users love:** one-tap logging; widgets and watch logging; customisable drink sizes; visuals that make progress feel real; friendly characters; reminders that feel helpful; custom drinks.

**What users hate:** ads in the logging path; paywalls on basics (custom drinks, editing history); reminders at the wrong time or too often; lost data or sync trouble; features that bloat a simple tool; no way to clear or move their data.

### 3.3 Borrow / Improve / Avoid

| Borrow | Improve on | Avoid |
|---|---|---|
| Widgets + watch/notification logging (WaterMinder, Waterllama) | Make quick-log free and ≤ 1 tap | Ads or paywalls anywhere near logging |
| Custom drinks with editable hydration factor (Waterllama) | Keep it free; add honest evidence copy (TRU-05) | Hiding basic customisation behind a subscription |
| Goal from body/activity/climate (Waterllama, WaterMinder) | Show *why* the number; add safety bounds | Black-box goals with no explanation |
| Delight moments (Waterllama confetti, Plant Nanny plants) | One tasteful celebration; no collectible overload | 100+ characters that overwhelm |
| Resume after missed days (Plant Nanny) | Streak freeze + weekly consistency | Hard resets that punish one missed day |
| Edit history (Waterllama) | Free, with a per-entry log | Locking edits |
| Share summary (Waterllama) | Optional, no account | Mandatory accounts |
| Accessibility declarations (WaterMinder) | Make it a first-class feature | Colour-only meaning |

### 3.4 Feature gap (only what the sources show; "?" = not verified)

| Feature | HydroFlow now | WaterMinder | Waterllama | Plant Nanny |
|---|---|---|---|---|
| Home/lock-screen widgets | No | Yes | Yes | ? |
| Watch app | No | Yes | Yes | ? |
| Multiple drink types | No (all water) | Yes | Yes (40+) | ? |
| Custom drinks/sizes | Sizes only | ? | Yes | ? |
| Personalised goal | No (manual) | Yes (HealthKit data) | Yes | Yes (body-based suggestions) |
| Edit history entries | No | ? | Yes (premium) | ? |
| Challenges | No | Yes | Yes | Yes (subscription) |
| Health platform sync | No | Yes (HealthKit) | ? | ? |
| Calendar / history view | 7-day bars + list | Stats | Calendar | Calendar |
| Streak softening | No | ? | ? | Yes |
| Quiet hours | No | ? | ? | ? |

---

## 4. Evidence base (so the app is *right*, not just pretty)

**Daily fluid needs.** The US National Academies report sets adequate total water intake at about **2.7 L/day for women and 3.7 L/day for men**, covering water from all beverages *and* food; roughly **20% comes from food**. Those are averages for healthy, sedentary people in temperate climates; heat and exercise raise needs. A reasonable *drinks* target is therefore about 2.2 L (women) and 3.0 L (men), as a starting estimate, not a prescription. The commonly repeated "8 glasses" has no solid research origin. → FEAT-02, TRU-04.

**Do all drinks count?** The 2016 beverage hydration index trial (Maughan et al., 72 fasted men, 13 drinks, 1 L each) found that milk and an oral rehydration solution were retained more than water, while cola, diet cola, hot and iced tea, coffee, lager, orange juice, sparkling water and a sports drink were not different from water for cumulative 4-hour urine output. It measures short-term retention under test conditions: do not market it as "milk hydrates 50% better". → FEAT-06, TRU-05.

**Too much water.** Healthy kidneys excrete roughly 0.8-1 L of water per hour; drinking far beyond that quickly can dilute blood sodium (hyponatremia). It is rare and mostly seen in endurance events, but a hydration app that nags people to "drink more" should have a guardrail. → TRU-01, TRU-02.

**Android scheduling rules.** On Android 13+ the `SCHEDULE_EXACT_ALARM` permission is not pre-granted to new apps, and `USE_EXACT_ALARM` is intended for alarm-clock and calendar apps. Google's own guidance says most apps should use inexact alarms. Hydration reminders do not need to-the-minute precision. → BUG-08, REM-04.

**Habit design.** Streaks work through loss aversion, but hard resets cause abandonment; Duolingo's own blog describes streak freezes as the flexibility valve, and Plant Nanny's update lets people resume after missing days. Secondary sources quote retention lifts from freezes; I could not verify those numbers independently, so rely on the mechanism rather than the figures. → FEAT-05.

**Storage ecosystem.** The original `hive` package is described by the community as unmaintained for years; `hive_ce` is a drop-in fork with the same box/adapter API and on-disk format. For time-stamped logs, SQLite (via `drift`) is the usual upgrade, and migrations from Hive to drift are a documented path. Note drift's default `DateTime` handling stores whole seconds in local time: store epoch milliseconds explicitly. → ARC-03.

**Widgets and health.** The `home_widget` package supports interactive widgets on Android and iOS 17+, but the widget UI itself is written natively. The `health` package supports a `WATER` data type on Health Connect and HealthKit; Health Connect on Google Play needs a permissions declaration. → FEAT-04, FEAT-08.

---

## 5. How to make it stand out

### Positioning

> **HydroFlow: the calm, honest hydration companion.** One tap to log, reminders that know when to stay quiet, goals that explain themselves, and your data stays yours.

You will not out-feature WaterMinder or out-charm Waterllama's art budget. You win by being the app that fixes what users of *both* complain about.

### The six pillars

| # | Pillar | Competitor weakness it exploits | Build (IDs) |
|---|---|---|---|
| 1 | **One tap, anywhere** | Logging takes too many taps; widgets/watch often premium | FEAT-04, REM-03, UX-11 |
| 2 | **Reminders that earn trust** | Night-time pings, too frequent, ignore progress | REM-01, REM-02, REM-05 |
| 3 | **Goals that explain themselves** | Black-box targets; no safety limits | FEAT-02, TRU-01, TRU-02, TRU-04 |
| 4 | **Forgiving habit loop** | Hard streak resets; progress-loss complaints | FEAT-05, FEAT-12 |
| 5 | **Private and ad-free by design** | Ads in the logging path; data collection; paywalled basics | TRU-03, FEAT-09, REL-06 |
| 6 | **Premium craft** | Cluttered or generic UI; contrast gaps | UX-03, UX-08, UX-09, UX-13 |

### What to deliberately *not* do
No ads. No guilt-tripping copy. No mandatory account. No collectible zoo. No paywall on logging, editing, widgets or export.

### Optional "wow" ideas (only after the core is solid)
- **Pace ring**: the hero shows not just how much, but whether you are ahead or behind where you *should* be by now (UX-02).
- **Adaptive nudge timing** from the user's own history; start with simple statistics, not ML (REM-10).
- **Honest hydration science mode**: a tap-to-learn card behind each number ("why 2.3 L?") (FEAT-02).

### Making it portfolio-worthy
A clean architecture, tests, CI, a beta with real users and a short case study (REL-03, REL-04) matter more to reviewers than another feature.

---

## 6. The "premium" spec

**Jobs to be done:** (1) log a drink in ≤ 1 tap; (2) remind me at helpful moments, otherwise stay quiet; (3) tell me if I'm on track; (4) never lose my data.

### 6.1 Home

```
┌──────────────────────────────────┐
│ Good morning                  ⚙  │
│                                  │
│          ╭──────────╮            │
│          │ ≈≈≈≈≈≈≈≈ │   1,250 ml │
│          │ ≈≈≈≈≈≈≈≈ │   of 2,200 │
│          ╰──────────╯  ▲ On pace │
│                                  │
│  [ Glass 250 ] [ Cup 150 ] [ + ] │   ← primary action, above the fold
│                                  │
│  Today · 4 drinks      🔥 5 days │
│   9:05  Glass   250 ml        ⋯  │   ← swipe to delete, tap to edit
│   7:40  Coffee  150 ml        ⋯  │
└─[ Home ]──[ History ]──[ Settings ]┘
```
Undo appears as a SnackBar after each add. One contextual line replaces the three overlapping messages.

### 6.2 Reminders
Active window (default 08:00-22:00); base interval (default about 90 min, user-set); skip when ahead of pace; stop at goal; snooze; mute until tomorrow; notification buttons (+250 ml, Snooze). Permission explained before it is requested.

### 6.3 Goal
Calculator with plain-language "why this number", range display, manual override, units (ml / fl oz), safety note and over-hydration guardrail.

### 6.4 History and insights
Week / month / year toggle; month heat-map; goal line; tap a day to see entries; "when do you drink most" histogram; weekly summary.

### 6.5 Onboarding (≤ 30 s to first log)
Units → goal (calculator or manual) → wake/sleep → notification permission (with value explained) → first log. Name optional.

### 6.6 Craft details
Water-fill animation (CustomPainter), light haptic on add and a distinct one at goal, optional sound, single daily celebration, reduce-motion respected, AMOLED dark option, 8-pt spacing grid, one type scale, tabular figures for numbers, 48 dp targets, AA contrast.

---

## 7. Technical blueprint

### 7.1 Target structure

```
lib/
  core/        clock.dart, constants.dart, units.dart
  data/        app_database.dart (drift), repositories/, migration_from_hive.dart
  domain/      streak.dart, goal_calculator.dart, stats.dart, guardrails.dart   (pure Dart, fully tested)
  reminders/   reminder_scheduler.dart, notification_service.dart, notification_actions.dart
  features/    home/, log/, history/, settings/, onboarding/
  theme/       app_theme.dart, tokens.dart (ThemeExtension), typography.dart
  main.dart
test/          domain/*, reminders/*, golden/*
```

### 7.2 Data model (SQLite via drift)

```sql
CREATE TABLE drink_type (
  id INTEGER PRIMARY KEY, name TEXT NOT NULL, icon TEXT NOT NULL, color INTEGER,
  hydration_factor REAL NOT NULL DEFAULT 1.0, sort_order INTEGER NOT NULL DEFAULT 0,
  archived INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE drink_entry (
  id INTEGER PRIMARY KEY,
  logged_at_ms INTEGER NOT NULL,               -- UTC epoch milliseconds
  local_day TEXT NOT NULL,                     -- 'YYYY-MM-DD' in the device zone when logged
  volume_ml INTEGER NOT NULL CHECK (volume_ml BETWEEN 1 AND 2000),
  drink_type_id INTEGER NOT NULL REFERENCES drink_type(id),
  counted_ml INTEGER NOT NULL,                 -- volume x factor snapshot
  source TEXT NOT NULL DEFAULT 'manual'        -- manual | notification | widget | health_sync
);
CREATE INDEX idx_entry_day ON drink_entry(local_day);

CREATE TABLE day_summary (                      -- goal snapshot per day (fixes BUG-04)
  local_day TEXT PRIMARY KEY, goal_ml INTEGER NOT NULL, freeze_used INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE app_setting (key TEXT PRIMARY KEY, value TEXT NOT NULL);
```
Totals are derived: `SUM(counted_ml) GROUP BY local_day`. Store epoch milliseconds explicitly rather than relying on drift's default `DateTime` mapping.

**Hive migration:** on first launch of the new version, read `history_*`, `goal`, `streak`, `waterContainers`, `reminder*`, `customTimes`, `userName`, `isDarkMode`; write one synthetic entry per historical day (source `'migrated'`), copy settings, set a `migrated` flag, and delete the box only after commit. Test: per-day totals identical before and after.

### 7.3 Streak algorithm (fixes BUG-02)

```dart
/// metDays: calendar days whose total >= that day's goal snapshot
/// frozenDays: days protected by a streak freeze
int currentStreak(Set<DateTime> metDays, Set<DateTime> frozenDays, DateTime today) {
  DateTime prev(DateTime d) => DateTime(d.year, d.month, d.day - 1);  // DST-safe
  var day = metDays.contains(today) ? today : prev(today);            // today is still open
  var streak = 0;
  while (true) {
    if (metDays.contains(day)) { streak++; }
    else if (!frozenDays.contains(day)) { break; }                    // frozen: neither adds nor breaks
    day = prev(day);
  }
  return streak;
}
```
Computed at read time, so it decays correctly and undo can never leave it stale. Freeze rule suggestion: earn one per 7 consecutive goal days (max 2); apply automatically when exactly one day is missed.

### 7.4 Reminder scheduler (fixes BUG-06, REM-01/02)

```
refresh()  runs on: app open/resume, entry added/edited, settings change, notification action, timezone change
  cancel reminder IDs (e.g. 1000-1099) only
  if today's goal met: schedule nothing for today; schedule tomorrow's first slot
  slots = every <interval> minutes between wake and sleep, for the next ~3 days
  for each slot in the future:
      expected = goal x fraction_of_active_window_elapsed(slot)
      if projectedConsumed(slot) >= expected: skip            # ahead of pace
      if slot - lastDrink < minGap: slot = lastDrink + minGap # just drank
  schedule each with inexact zonedSchedule + unique id
```
Keep the window to about 3 days: this stays far below the iOS cap on pending local notifications (64) and naturally pauses reminders if the user has gone silent for days; show a "Still there?" notification at the end. Use distinct ID ranges for reminders vs milestones.

### 7.5 Notification actions
Use the plugin's notification-action support with a top-level `@pragma('vm:entry-point')` background callback. The callback opens the database, inserts an entry (`source: 'notification'`), then calls `refresh()`. A multi-isolate-safe store (SQLite) avoids the box-already-open issues you would get with Hive.

### 7.6 Dependency changes

| Now | Proposed | Why |
|---|---|---|
| `hive`, `hive_flutter` | `drift` + `drift_flutter` (or `hive_ce` as an interim step) | maintained; queries; isolate-safe |
| `provider` | keep, or `flutter_riverpod` | testability |
| `flutter_local_notifications` | keep (check release notes when upgrading) | actions, scheduling |
| `timezone` | keep **+ `flutter_timezone`** | BUG-01 |
| `percent_indicator` | remove (custom water-fill painter) | UX-03 |
| (none) | `home_widget` | FEAT-04 |
| (none) | `health` (optional) | FEAT-08 |
| (none) | `fl_chart` (optional) or custom painters | UX-06 |
| (none) | `share_plus`, `path_provider`, `csv` | FEAT-09/11 |
| dev: none | `clock`, `mocktail`, golden-test setup, stricter lints | ARC-04..07 |

---

## 8. Roadmap

| Phase | Goal | Exit criteria |
|---|---|---|
| **0 · Stabilise** (13 items) | Fix what is broken; tests exist for streak, day rollover and stats. | Reminder fires at the right local time on a real device; streak and midnight scenarios in the QA script pass. |
| **1 · Foundation** (12 items) | Entry-level data model, maintained storage, design system, clean architecture. | Every drink is a timestamped entry; old Hive data migrated with identical daily totals; no hard-coded colours left. |
| **2 · Core usefulness** (14 items) | Reminders v2, quick logging, goal calculator, editable log, safety guardrails. | A user can log in one tap from a notification; reminders respect quiet hours and stop once the goal is met. |
| **3 · Premium polish** (21 items) | Onboarding, hero visual, history v2, accessibility, motion, settings. | Time-to-first-log under 30 s for a new user; accessibility checks pass (contrast, TalkBack, 200% text). |
| **4 · Differentiators** (10 items) | Forgiving streaks, drink types, insights, health sync, data export, milestones. | Streak freeze works; export/import round-trips; optional health sync does not duplicate entries. |
| **5 · Ship & stand out** (18 items) | Store assets, beta test, README/case study, localisation, watch. | Beta feedback triaged; store listing and privacy policy ready; case study written. |

**Order of attack:** write characterisation tests for the buggy behaviour (ARC-04) → fix BUG-01/02/03 → introduce the entry model and migration (FEAT-01, ARC-03) → rebuild reminders (REM-*) → theme and UI (UX-*) → differentiators.

---

## 9. Success metrics and QA script

**Targets** (calibrate with your beta; these are goals, not measured facts)
- Time from install to first log: under 30 s
- Reminders arriving within ±5 min of plan: ≥ 95% across 3 devices (include one aggressive-battery-saver brand)
- Crash-free sessions: ≥ 99.5%
- Reminder opt-out after week 1: track it; investigate if it is high
- Share of logs made from outside the app (widget/notification): track it

**Manual test script** (run before each release)

| # | Scenario | Expected |
|---|---|---|
| T1 | Device timezone UTC+5:30; add custom time = now + 2 min | Fires on time. Change timezone to UTC-5: still fires at local time |
| T2 | Leave app backgrounded across 23:59; log at 00:01 | Counts for the new day; two separate days in history |
| T3 | Streak: goal at 21:00 day 1, 18:00 day 2 | Streak = 2 |
| T4 | Streak: skip day 3, no freeze; goal day 4 | Streak = 1 (or preserved if a freeze applies) |
| T5 | Edit goal from 2000 to 2500 | Earlier days keep their original goal |
| T6 | Deny notification permission | Clear banner, no "reminders on" false state |
| T7 | Reboot phone | Reminders still scheduled |
| T8 | Reach goal | No further reminders today |
| T9 | Log 1.5 L inside 30 minutes | Gentle over-hydration notice |
| T10 | Dark mode, 200% text, TalkBack/VoiceOver on all screens | No clipped text; all controls labelled; contrast AA |
| T11 | Upgrade from the old version with existing data | Per-day totals identical |

**Risk register**

| Risk | Mitigation |
|---|---|
| Android battery optimisers kill reminders on some brands | REM-07 help screen + test notification; document |
| Play review: Health Connect, exact alarms | Skip exact alarms by default; check the current Health Connect policy before FEAT-08 |
| Data loss in the Hive → SQLite migration | Backup-before-migrate, flag only after commit, T11 |
| Over-gamification | Pillars 4-6; one celebration per day; no collectibles |
| Health liability | TRU-01/02/04/05 wording, bounds, notices |
| Scope creep | Phases are gated by exit criteria; P3 items wait |

---

## 10. Master backlog

Priority: **P0** broken / must fix · **P1** high value · **P2** worthwhile · **P3** later or optional. Effort: **S** about 2 h · **M** about 6 h · **L** about 16 h · **XL** about 40 h (rough planning values). The tracker computes totals from these.

### Bugs & correctness (20)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `BUG-01` | P0 | S | 0 | **Custom-time reminders likely fire at the wrong hour (timezone never set).** tz.initializeTimeZones() is called but tz.setLocalLocation() never is, so tz.local keeps the package default (UTC). A reminder set for 08:30 by a UTC+5:30 user would fire at 14:00. Fix: add flutter_timezone, set the local location at startup and when the device timezone changes. Verify by logging tz.local.name and scheduling a test 1 minute ahead (check the installed flutter_timezone API; it changed between major versions). | services/notification_service.dart (init) |
| `BUG-02` | P0 | M | 0 | **Streak calculation is wrong in four ways.** (1) Uses now.difference(lastActiveDate).inDays, i.e. 24-hour blocks not calendar days: goal hit at 6 pm after 9 pm yesterday is 21 h = 0 days, so the streak does not grow. (2) lastActiveDate defaults to 'now' on first launch, so the first goal day leaves the streak at 0. (3) The streak never decays: after missed days the old number stays until the next goal day. (4) Undo below the goal does not revert it. Fix: derive the streak from the set of calendar days that met their goal (see report section 7.3). | providers/water_provider.dart (checkAndUpdateStreak) |
| `BUG-03` | P0 | M | 0 | **Midnight rollover only happens at app launch.** The daily reset lives in loadData(), which runs once when the provider is created. If the process survives past midnight (normal on Android), 'consumed' keeps yesterday's total and saveData() writes it under the new date key, corrupting history. Fix: stamp every entry with its own date; re-check the day on app resume (WidgetsBindingObserver) and at midnight. | providers/water_provider.dart; screens/home_screen.dart |
| `BUG-04` | P1 | M | 1 | **Changing the goal rewrites history.** Goal-hit counts, the 'Goal Crusher' badge and the history 'Goal met' label compare past days against the current goal. Store the goal in force for each day (goal snapshot). | water_provider.dart (getWeeklyGoalHitCount, getUnlockedBadges); analytics_history_screen.dart |
| `BUG-05` | P1 | S | 1 | **Zero-intake days are missing from all-time stats.** History keys are only written when water is added, so getAverageIntake() and getTrackedDaysCount() ignore days with nothing logged and the average looks better than reality. Compute over calendar days since first use. | providers/water_provider.dart |
| `BUG-06` | P1 | M | 2 | **'Smart' reminders only run while the app is open.** smartNotify() is driven by a 30-minute Timer in HomeScreen. It does not run when the app is backgrounded or closed, and when it does run the user is already looking at the app. lastDrinkTime is not persisted (reset to launch time), so the 60-minute rule cannot fire right after launch. Replace with scheduled, pace-aware notifications (REM-02) and delete the timer. | screens/home_screen.dart; notification_service.dart; water_provider.dart |
| `BUG-07` | P1 | S | 0 | **Reminder settings save before validating; failures are silent.** _saveSettings() persists reminderOn/mode/times first, then cancelAll(), then asks for permission. If permission is denied or no custom time exists, storage and UI say reminders are ON while nothing is scheduled. cancelAll() also clears every notification, not just reminders. Fix order: validate, request permission, schedule, then persist; cancel only reminder IDs. | screens/reminder_settings_screen.dart |
| `BUG-08` | P1 | S | 0 | **Exact-alarm permission requested for simple hourly reminders.** Hydration reminders do not need exact timing. On Android 13+ SCHEDULE_EXACT_ALARM is not pre-granted to new apps, and Google Play limits exact-alarm permissions to alarm/calendar-style apps. Asking adds friction (a trip to system settings) and store-review risk. Default to inexact scheduling; offer exact only for user-picked specific times, and handle denial gracefully. | services/notification_service.dart |
| `BUG-09` | P2 | S | 0 | **Dark mode glitch: bottom navigation bar is hard-coded white.** MainNavigationScreen sets backgroundColor: Colors.white and fixed selected/unselected colours, overriding the dark theme. Settings reads water.isDarkMode while other screens read Theme brightness. Use theme tokens everywhere (UX-08). | screens/main_navigation_screen.dart; screens/settings_screen.dart |
| `BUG-10` | P2 | S | 0 | **Poppins font is declared but never bundled.** ThemeData sets fontFamily 'Poppins' but pubspec.yaml registers no fonts, so the platform default is used silently. Bundle the font files and declare them (or pick another family). | main.dart; pubspec.yaml |
| `BUG-11` | P2 | S | 3 | **Name prompt: 'User' sentinel re-triggers and cannot be skipped.** Onboarding is decided by userName == 'User'. A person who types 'User' is asked on every launch, and the dialog is non-dismissible, delaying first value. Use an explicit onboardingDone flag and make the name optional (UX-01). | screens/home_screen.dart; dialogs/name_dialog.dart |
| `BUG-12` | P2 | S | 0 | **No sane bounds on goal, container size or emoji field.** Goal accepts any positive integer (1 ml or 99,999 ml); container amount has no upper limit; the emoji field accepts arbitrary text. Clamp goal (e.g. 500-6000 ml) and container (e.g. 10-2000 ml); validate a single emoji or icon. Ties to TRU-01. | sheets/settings_sheet.dart; widgets/water_buttons_row.dart; water_provider.dart |
| `BUG-13` | P2 | M | 2 | **Undo is single-level and not persisted.** lastAddedAmount lives only in memory: a second add overwrites the undo target and a restart loses it. Older mistakes cannot be fixed because only daily totals are stored. Solved properly by the entry log (FEAT-01, UX-05). | providers/water_provider.dart (undoLastAdd) |
| `BUG-14` | P2 | S | 3 | **Copy and logic inconsistencies on Home.** getSmartMessage() assumes a 250 ml glass regardless of the user's containers; the streak card says 'Keep the streak alive' even after today's goal is met; three text lines (status, smart message, motivation) overlap. Consolidate into one contextual line. | water_provider.dart; widgets/streak_section.dart; widgets/progress_card.dart |
| `BUG-15` | P3 | S | 1 | **Dead and duplicated code.** getUnlockedBadges()/getUpcomingBadges() are never shown in the UI; setUserName() and updateUserName() are identical; the default containers are defined twice; Windows branches post a fake 'not supported' notification; dart:io Platform checks would crash a web build. | water_provider.dart; notification_service.dart |
| `BUG-16` | P3 | S | 1 | **Deprecated APIs and template metadata.** withOpacity (5 uses) and primarySwatch are legacy; pubspec description and README are still the Flutter template; the app is called 'Water Reminder', 'water_reminder_app' and 'HydroFlow' in different places. | widgets/*; main.dart; pubspec.yaml; README.md |
| `BUG-17` | P1 | S | 0 | **Native config audit (Android audited; iOS not built yet).** Android manifest, Gradle file and drawables were audited: results in report section 2.6 and items BUG-18, BUG-19, REL-07. iOS: Info.plist and AppDelegate look like a fresh template; there is no Podfile or entitlements file, so iOS has probably never been built. Revisit iOS notification setup (foreground delegate, permission timing) when you first run on an iPhone. | android/*; ios/Runner |
| `BUG-18` | P0 | S | 0 | **Manifest is missing the boot permission and the plugin's scheduled-notification receivers.** AndroidManifest.xml declares POST_NOTIFICATIONS and SCHEDULE_EXACT_ALARM only. The plugin's setup guide for scheduled notifications also asks for RECEIVE_BOOT_COMPLETED, a ScheduledNotificationReceiver and a ScheduledNotificationBootReceiver. Without them, scheduled reminders may not display and are lost after a reboot. Add them (snippet in the chat reply and report section 2.6), then test: schedule a reminder 2 minutes ahead, close the app, wait; then reboot and check it is still scheduled. I could not confirm whether the plugin version you use merges these automatically, so add them to be safe. | android/app/src/main/AndroidManifest.xml |
| `BUG-19` | P1 | S | 0 | **Notification small icon is the colour launcher icon.** Init uses @mipmap/ic_launcher and res/drawable only contains launch_background.xml. Android status-bar icons should be a white-on-transparent silhouette, otherwise they often show as a flat grey or white square. Create ic_stat_water (Android Studio: New > Image Asset > Notification Icons), put it in res/drawable*, and pass its name to AndroidInitializationSettings. | services/notification_service.dart; android/app/src/main/res/drawable* |
| `BUG-20` | P0 | S | 0 | **Original widgets imported files outside lib/ (would not compile).** water_buttons_row.dart, streak_section.dart and greeting_section.dart imported ../../providers/... and ../../utils/..., which point outside lib/. Fixed to ../providers/... and ../utils/... in the merged project. If your real project keeps these widgets in sub-folders, keep your own paths. | lib/widgets/water_buttons_row.dart; streak_section.dart; greeting_section.dart |

### Reminders (10)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `REM-01` | P1 | M | 2 | **Quiet hours / active window (wake and sleep times).** Today 'every hour' fires around the clock, including at night, which is a top user complaint in this category. Add wake and sleep times (default 08:00-22:00) and schedule only inside them. | notification_service.dart; reminder_settings_screen.dart |
| `REM-02` | P1 | L | 2 | **Pace-aware rolling schedule (replaces Timer + periodicallyShow).** On every app open, log, settings change and notification action: cancel reminder IDs, then schedule the next ~3 days of one-shot reminders. Skip slots when the user is ahead of pace; push a slot out after a recent drink; schedule nothing once today's goal is met. Algorithm in report section 7.4. | new: reminders/reminder_scheduler.dart |
| `REM-03` | P1 | M | 2 | **Notification actions: +amount, Snooze, Skip.** Let people log from the notification without opening the app. Needs a top-level background callback and storage that is safe to open from a background isolate (another reason for SQLite, ARC-03). | notification_service.dart; main.dart |
| `REM-04` | P1 | S | 2 | **Permission flow: explain, then ask; recover from denial.** Ask for notification permission after showing value (not at first scheduling failure). If denied, show a clear banner with a deep link to system settings. Exact alarms only for specific-time reminders, with an explanation. On iOS the plugin's default init settings request permission at launch (verify for the version in use); set the request flags to false and ask during onboarding instead. | notification_service.dart; onboarding |
| `REM-05` | P2 | M | 4 | **Adaptive back-off, daily cap and 'mute until tomorrow'.** If several reminders in a row are ignored, reduce frequency; enforce a max per day; add 'mute until tomorrow' (requested by users of existing apps). | reminder_scheduler.dart |
| `REM-06` | P2 | S | 2 | **Message variety and a guilt-free tone.** Single fixed text ('It's time to hydrate'). Rotate a pool of short, friendly messages; reference progress ('1.2 L down, 1 L to go'); never scold. Keep strings localisable. | notification_service.dart |
| `REM-07` | P2 | M | 3 | **Reliability tooling: boot/timezone/DST resync, OEM battery help, 'Test reminder'.** Reschedule after reboot, timezone change and DST. Add a 'Reminders not arriving?' screen with a test notification and guidance for aggressive battery optimisation on some Android brands (general knowledge; verify per brand). | notification_service.dart; settings |
| `REM-08` | P2 | S | 3 | **Separate notification channels (Reminders, Milestones, Weekly summary).** So users can mute one kind without losing the rest. On iOS use a passive interruption level for routine reminders. | notification_service.dart |
| `REM-09` | P3 | L | 5 | **Context triggers (meals, post-workout, hot-day nudge).** Optional, opt-in anchors: after meal times, after a logged workout (via health sync), or a heat bump. Each adds permissions or data, so keep opt-in. | reminder_scheduler.dart |
| `REM-10` | P3 | L | 5 | **Adaptive timing learned from the user's own history.** Start with simple statistics (when does this user usually forget?). Only consider an on-device ML model if the data justifies it; do not over-engineer. | reminder_scheduler.dart; insights |

### UX / UI (17)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `UX-01` | P1 | M | 3 | **Onboarding: units, goal, wake/sleep, permission (skippable).** Replace the blocking name dialog with a 3-4 step flow that ends with the first log. Goal step uses the calculator (FEAT-02). Name optional. Target: under 30 seconds to first log. | new: onboarding/*; remove dialogs/name_dialog.dart |
| `UX-02` | P1 | M | 3 | **Home hierarchy: primary action first, one message, pace indicator.** Currently stacks greeting, streak card, two text lines, ring card, Undo/Reset and only then the add buttons (often below the fold). Put the add buttons directly under the hero; show one contextual line; show 'on pace / behind' on the ring. | screens/home_screen.dart; widgets/* |
| `UX-03` | P1 | M | 3 | **Water-fill hero visual, haptics, optional sound, goal celebration.** Replace the progress ring with an animated water fill (CustomPainter wave); light haptic on add, distinct haptic at goal; one tasteful celebration per day; honour reduce-motion and a mute switch. | widgets/progress_card.dart |
| `UX-04` | P1 | S | 3 | **Undo via SnackBar; demote destructive 'Reset Today'.** Standard pattern: SnackBar with Undo after each add. Move Reset into an overflow menu or the log screen; it currently has equal visual weight to Undo. | screens/home_screen.dart |
| `UX-05` | P1 | M | 2 | **Today's log: timestamps, swipe to delete, edit, backdate.** List today's entries with time and size; swipe to delete, tap to edit amount/time; 'add a forgotten drink' with a time picker. Requires FEAT-01. | new: screens/log_screen.dart |
| `UX-06` | P1 | L | 3 | **History v2: week/month/year, calendar heat-map, goal line, day detail.** Currently a hand-built 7-day bar chart plus an unbounded list of days. Add range toggle, month heat-map, goal line on charts, tap a day to see its entries, and time-of-day insights. | screens/analytics_history_screen.dart |
| `UX-07` | P2 | M | 3 | **Settings restructure.** Add units, theme (System / Light / Dark / AMOLED), sound and haptics, quiet hours, data (export / import / delete all), about, privacy. Group into sections. | screens/settings_screen.dart |
| `UX-08` | P1 | L | 1 | **Design system: Material 3 theme + token extension.** 179 hard-coded Color(0x...) literals and 56 'isDark ?' ternaries across the code. Build a ColorScheme.fromSeed theme plus a ThemeExtension for custom tokens (surface tints, water gradient, success), spacing and radius scales, and delete the ternaries. | main.dart; new: theme/*; all screens and widgets |
| `UX-09` | P1 | M | 3 | **Accessibility pass.** Measured: white text on the home gradient is 2.5:1 at the start colour and 1.7:1 at the end (WCAG AA needs 4.5:1 for normal text, 3:1 for large). Also: Semantics labels for the ring and emoji buttons, text scale to 200%, 48 dp tap targets, never rely on colour alone, TalkBack/VoiceOver run-through. | widgets/progress_card.dart; all screens |
| `UX-10` | P2 | S | 3 | **Real typography: bundled typeface and a type scale.** Pair with BUG-10. Define 5-6 text styles and use them via Theme.textTheme instead of per-widget sizes. | theme/*; pubspec.yaml |
| `UX-11` | P2 | M | 3 | **Drink buttons: icons instead of emoji, reorder, quick custom amount.** Emoji render differently per platform. Use a small icon set; allow drag-to-reorder; add a '+ custom' stepper (long-press to adjust by 50 ml) so one-off amounts take two taps. | widgets/water_buttons_row.dart |
| `UX-12` | P2 | S | 3 | **Empty, loading and error states.** First-day history is mostly zeros and a blank list. Add friendly empty states, skeletons where data loads, and error toasts for storage/permission failures. | analytics_history_screen.dart; all |
| `UX-13` | P3 | M | 3 | **Motion system: animated counters, transitions, press states.** Consistent 200-400 ms durations and easing; animated number changes; shared transitions between Home and Log. Respect reduce-motion. | theme/*; widgets/* |
| `UX-14` | P3 | S | 5 | **Brand: one name, icon, adaptive icon, splash.** Pick one product name (HydroFlow?) and use it in pubspec, manifest, title and store. Create adaptive icon and native splash. | pubspec.yaml; android/ios assets |
| `UX-15` | P3 | M | 3 | **Tablet, landscape, foldable and RTL checks.** Constrain content width, test landscape, large text and right-to-left layouts. | all screens |
| `UX-16` | P2 | M | 3 | **Onboarding: shorten, allow skipping the profile, end with a first drink.** Phase 5 onboarding is 8 screens and about 90 seconds, the profile step is mandatory and it ends without logging a drink. Target: under 30 seconds to first log, with a manual-goal shortcut. Also split the 1,200-line ob_screens.dart. | lib/screens/onboarding/* |
| `UX-17` | P2 | M | 3 | **Restyle Analytics and Settings to the new design (AppColors, motion).** Home, Medicine and onboarding use the new tokens and animations; Analytics, Settings, Reminder Settings and the profile sheet still use the older hard-coded colours and have no entrance motion. Move them over so the whole app feels consistent. | screens/analytics_history_screen.dart; settings_screen.dart; reminder_settings_screen.dart; sheets/settings_sheet.dart |

### Features (17)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `FEAT-01` | P1 | L | 1 | **Entry-level data model (every drink is a timestamped entry).** Today only daily totals are stored, which blocks edit/delete, time-of-day insights, widgets, health sync and accurate undo. Store entries (time, size, type, source) and derive totals. Schema in report section 7.2. | new: data/* |
| `FEAT-02` | P1 | M | 2 | **Goal calculator with 'why this number'.** Inputs: weight (optional), activity, climate, sex or 'prefer not to say'. Baseline from the US National Academies adequate intakes (total water about 2.7 L women / 3.7 L men, about 20% from food) so drink-fluid target is roughly 2.2 L / 3.0 L; show a range, explain, allow override. Activity/heat increments need a cited source before shipping. | new: goal/* |
| `FEAT-03` | P1 | M | 2 | **Units: ml and fl oz.** Everything is hard-coded to ml. Add unit setting with conversion, unit-aware presets (e.g. 8 fl oz glass) and input validation per unit. | provider; all UI strings |
| `FEAT-04` | P1 | L | 2 | **Quick-log outside the app: widgets, shortcuts, Quick Settings tile.** Android home-screen widget with +buttons, iOS widget (interactive from iOS 17), launcher shortcuts, optional Android Quick Settings tile. The home_widget package covers data flow; native widget UI is still written natively. Target: logging in at most 1 tap from outside the app. | new: widgets/native; pubspec.yaml |
| `FEAT-05` | P1 | M | 4 | **Streak v2: calendar-day logic, streak freeze, weekly consistency.** Forgiving by design: earn a freeze (e.g. 1 per 7-day streak, max 2), show 'welcome back' instead of a hard reset, add a weekly consistency score (e.g. 5 of 7 days). Duolingo and Plant Nanny both soften streak loss. | new: domain/streak.dart |
| `FEAT-06` | P2 | M | 4 | **Drink types with an editable 'counts as %' factor.** Water, tea, coffee, milk, juice, sparkling, sports drink, alcohol. Default every non-alcoholic drink to 100%, let users edit; make alcohol conservative. Optional per-drink caffeine/calories. See TRU-05 for evidence limits. | data/drink_type; UI |
| `FEAT-07` | P2 | M | 4 | **Insights: time-of-day, weekday pattern, weekly summary.** e.g. 'Most of your water comes after 6 pm; a glass with breakfast would balance your day.' Weekly summary notification on a chosen day. | new: insights/* |
| `FEAT-08` | P2 | L | 4 | **Health Connect / HealthKit water sync (opt-in).** The 'health' package supports a WATER type on both platforms. Needs de-duplication (source tag) and, for Google Play, a Health Connect permissions declaration; check current Play policy before building. | new: integrations/health |
| `FEAT-09` | P2 | M | 4 | **Data ownership: export CSV/JSON, import, delete all, backup.** Users of existing apps complain they cannot clear or move their history. Provide export/import, 'delete all data', and configure Android auto-backup for the database. | settings; data/* |
| `FEAT-10` | P3 | XL | 5 | **Wear OS / Apple Watch companion.** Start by relying on notification actions showing on paired watches (REM-03). A dedicated watch app is a large separate effort. | separate targets |
| `FEAT-11` | P3 | L | 5 | **Share card and optional friend challenges (privacy-first).** Shareable daily summary image (no account needed). Challenges only if you add accounts, which has a privacy and moderation cost; keep out of v1. | new |
| `FEAT-12` | P2 | M | 4 | **Milestones: wire up the unused badge logic.** Badge logic already exists in the provider but is never shown. Surface it as restrained milestones (7 / 30 / 100 / 365 days) with a calm celebration; avoid collectible overload. | water_provider.dart; new UI |
| `FEAT-13` | P3 | M | 5 | **Localisation (ARB) including regional languages and RTL.** All strings are hard-coded English. Move to ARB files; add the languages of your target audience. | all UI |
| `FEAT-14` | P3 | L | 5 | **Weather-adjusted goal (opt-in).** Hot days raise needs. Requires location or manual city plus a weather API: privacy and reliability cost. Optional. | goal/* |
| `FEAT-15` | P3 | M | 4 | **Cosmetic personalisation: accent colours, bottle styles, icon variants.** Premium feel without paywalling the core. Keep it tasteful. | theme/* |
| `FEAT-16` | P3 | L | 5 | **Decide on a Medicine / medication-reminder tab.** Phase 5 text assumed a Medicine tab and MedicineProvider that were not in the files supplied; the wording was removed. If you want medication reminders, treat it as separate scope with its own health disclaimers and Play health-app declarations. | new feature |
| `FEAT-17` | P2 | M | 4 | **Medicine v2: Taken / Snooze on the notification, adherence history, refills.** v1 has times, weekdays, a daily checklist and reminders. Next: action buttons on the notification (needs the background callback and an isolate-safe store, see ARC-03), a history view of taken/missed doses, and optional refill reminders. | notification_service.dart; medicine_provider.dart; medicine_screen.dart |

### Trust & safety (6)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `TRU-01` | P1 | M | 2 | **Over-hydration guardrail.** Healthy kidneys excrete roughly 0.8-1 L per hour; far more than that in a short time can dilute blood sodium (rare, but serious). Warn gently when more than about 1 L is logged within an hour; cap goal ranges; avoid copy that urges 'drink more' once the goal is met. | domain/guardrails.dart; UI |
| `TRU-02` | P1 | S | 2 | **'Not medical advice' and fluid-restriction notice.** Add a short notice at goal setup: general estimate only; people told to limit fluids by a clinician should follow that advice. Offer to switch goal reminders off. | onboarding; goal screen |
| `TRU-03` | P1 | S | 5 | **Privacy-first posture and honest store data-safety form.** Offline-first, no ads, no trackers, plain-language privacy policy. Many apps in this category are criticised for ads and data collection; make privacy a selling point. | store listing; policy page |
| `TRU-04` | P2 | S | 2 | **Evidence-literate copy.** Avoid presenting '8 glasses' as science; mention that about 20% of water intake comes from food and that adequate intake figures are averages, not requirements. | goal screen; tips |
| `TRU-05` | P2 | S | 4 | **Honest drink-factor claims.** The beverage hydration index study used 72 fasted men and 13 drinks; milk and an oral rehydration solution retained more fluid than water over 2-4 h, while tea, coffee, cola and lager did not differ much from water. Describe it as short-term fluid retention, not 'hydrates better'. | drink-type UI copy |
| `TRU-06` | P1 | S | 3 | **Decide the minimum age and the Play target-audience declaration.** The onboarding profile slider starts at 10. A health-profile screen reachable by 10-12 year olds raises children's-privacy obligations (Google Play Families policy, COPPA-style rules). Options: start at 13 or 18 and declare the matching audience, or stop asking for age (the formula only uses under 18 and 55+). | lib/screens/onboarding/ob_screens.dart (age slider); Play Console |

### Architecture & quality (10)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `ARC-01` | P1 | M | 1 | **Typed models and enums.** Replace List<Map<String, dynamic>> containers and string reminder modes with DrinkPreset, ReminderMode, DayLog and similar classes. | providers/water_provider.dart; all UI |
| `ARC-02` | P1 | L | 1 | **Split the 380-line WaterProvider.** It mixes persistence, domain rules, statistics, badges and message copy. Separate repository (storage), pure domain functions (streak, goal, stats) and thin notifiers. Consider Riverpod for compile-time safety and easier tests; plain Provider is fine if the split is clean. | providers/*; new: domain/*, data/* |
| `ARC-03` | P1 | L | 1 | **Storage: leave unmaintained 'hive'; use hive_ce or SQLite (drift).** hive ^2.2.3 has not been updated for years; hive_ce is a maintained drop-in. For an entry log with date-range queries, edits, export and background-isolate access, SQLite via drift fits better. Write a one-time migration from the old box and verify daily totals match. | main.dart; pubspec.yaml; data/* |
| `ARC-04` | P1 | M | 0 | **Unit tests for streak, rollover, stats and goal rules + CI.** There is no test directory. Write tests first against the buggy behaviour you want to fix, then fix. Add a GitHub Actions workflow: flutter analyze and flutter test. | new: test/*; .github/workflows |
| `ARC-05` | P2 | M | 1 | **Clock abstraction and a single dayKey helper.** Inject a clock so date logic is testable; one function maps an instant to the local calendar day; use DateTime(y, m, d - 1) rather than subtract(Duration(days: 1)) to stay DST-safe. | new: core/clock.dart |
| `ARC-06` | P2 | S | 1 | **Stricter lints and formatting.** Enable stricter analysis options, fix findings, run dart format in CI. | analysis_options.yaml |
| `ARC-07` | P2 | M | 3 | **Widget and golden tests (light, dark, large text).** Golden tests for Home, Log, History and Settings in light/dark and at 200% text scale to catch regressions in the premium look. | test/* |
| `ARC-08` | P2 | S | 1 | **Central constants and config.** Default containers, goal ranges, reminder intervals and message pools in one place instead of repeated literals. | new: core/constants.dart |
| `ARC-09` | P3 | M | 3 | **Performance hygiene and file size.** Stats helpers re-scan box.keys several times per rebuild; cache aggregates. Split the ~20 KB widget/screen files (water_buttons_row, analytics_history_screen) into smaller widgets. | analytics_history_screen.dart; water_buttons_row.dart |
| `ARC-10` | P3 | S | 5 | **Error reporting policy that respects privacy.** Either opt-in crash reporting or local-only logs the user can share. Decide and document. | main.dart |

### Release & portfolio (8)

| ID | Pri | Effort | Phase | Item | Where |
|---|---|---|---|---|---|
| `REL-01` | P2 | M | 5 | **Store assets and listing.** Name, icon, screenshots (light and dark), short and long description, keywords, privacy policy URL. | stores |
| `REL-02` | P2 | S | 5 | **README rewrite.** Pitch, screenshots or GIF, feature list, architecture diagram, setup steps, roadmap link. | README.md |
| `REL-03` | P2 | M | 5 | **Closed beta with real users.** Internal testing track / TestFlight with 5-10 people for a week; measure time-to-first-log, reminders received on time, and what they turn off. | stores; feedback form |
| `REL-04` | P2 | M | 5 | **Case-study write-up.** Problem, competitor research, decisions, before/after, metrics. This is what makes the project read as engineering, not a tutorial. | docs/ or blog |
| `REL-05` | P3 | S | 5 | **Versioning, changelog and release checklist.** Semantic versions, CHANGELOG.md, a repeatable release checklist. | repo root |
| `REL-06` | P3 | S | 5 | **Document the monetisation decision.** Suggested stance: free core, no ads, optional one-time 'Pro' for cosmetics/extras. Existing apps are criticised for aggressive ads and paywalls. | docs/ |
| `REL-07` | P2 | S | 5 | **Replace placeholder app id, signing key and app label.** applicationId and namespace are com.example.water_reminder_app (Google Play does not accept the com.example prefix), the release build type is signed with the debug key, and the launcher label is 'water_reminder_app'. Choose a real id (changing it later means a new app), create a release keystore, and set the label to your product name. | android/app/build.gradle.kts; AndroidManifest.xml |
| `REL-08` | P1 | S | 5 | **Play Console: target audience and health-app declarations.** Choose the target audience to match the app (suggest 13+ or adults), complete the Health apps declaration because of medicine reminders, and make sure the Data safety form matches what the app really does (all data stays on the phone). Apple App Store needs equivalent privacy answers. | Play Console; App Store Connect |


---

## 11. Sources

**Competitors and users**
- WaterMinder, App Store listing (features, in-app purchases, accessibility): https://apps.apple.com/us/app/-/id653031147 · https://apps.apple.com/sa/app/id653031147
- WaterMinder user review (history deletion, mute request): https://apple.co/365IUwh
- WaterMinder feedback summary ▲: https://kimola.com/reports/unlock-insights-waterminderr-app-user-feedback-report-app-store-us-148033
- Waterllama, App Store listings and reviews: https://apps.apple.com/au/app/id1454778585?l=en-au · https://apps.apple.com/hk/app/id1454778585 · https://apple.co/3R3OeoP
- Waterllama UX showcase: https://screensdesign.com/showcase/water-tracker-waterllama
- Plant Nanny: https://en.wikipedia.org/wiki/Plant_Nanny · https://apple.co/2CE8xCC · https://mobilesyrup.com/?p=602940
- Plant Nanny progress-loss analysis ▲: https://marlvel.ai/api/llm/apps/games/viridi
- Ads, paywalls, reminder frequency: https://justuseapp.com/en/app/1505774276/drink-water-reminder/reviews · https://nuunlife.com/blogs/news/get-the-scoop-on-water-tracking-apps · https://forums.macrumors.com/threads/what-if-any-water-reminder-app-do-you-use.2456156/page-2 · https://unstar.app/blog/health-fitness-app-reviews-what-users-really-want-2026 ▲ · https://dev.to/thedolceway/i-built-a-hydration-reminder-app-in-a-weekend-and-what-i-learned-28m4 · https://contextsdk.com/blogposts/beating-the-day-1-drop-how-health-fitness-apps-can-build-habits-with-contextual-nudges

**Science**
- US National Academies, water/salt/potassium intake report: https://www.nationalacademies.org/news/report-sets-dietary-intake-levels-for-water-salt-and-potassium-to-maintain-health-and-reduce-chronic-disease-risk
- Maughan et al. 2016, beverage hydration index (Am J Clin Nutr 103:717-723): https://research.bangor.ac.uk/en/publications/a-randomized-trial-to-assess-the-potential-of-different-beverages/ · https://stir.ac.uk/research/hub/publication/577765 · summary: https://www.mysportscience.com/post/2016/10/17/hydrating-properties-of-various-drinks
- Water intoxication overview: https://www.medicalnewstoday.com/articles/318619

**Platform and tooling**
- Android alarms guidance: https://developer.android.com/training/scheduling/alarms · Android 14 exact-alarm changes: https://developer.android.com/about/versions/14/changes/schedule-exact-alarms
- flutter_local_notifications (setup incl. local timezone): https://github.com/maikub/flutter_local_notifications
- Hive status / hive_ce: https://pub.dev/packages/juice_storage/versions/2.3.0/changelog · Hive → drift migration notes: https://startdebugging.net/2026/10/migrate-a-flutter-app-from-hive-to-drift/
- home_widget: https://github.com/abausg/home_widget · https://medium.com/@ABausG/interactive-homescreen-widgets-with-flutter-using-home-widget-83cb0706a417
- health package: https://pub.dev/packages/health · Health Connect on Play (verify against Google's current policy): https://docs.tryvital.io/wearables/guides/android-health-connect

**Habit design**
- Duolingo on streaks and streak freeze: https://blog.duolingo.com/how-duolingo-streak-builds-habit
- Streak mechanics summary ▲: https://mwm.ai/glossary/daily-streak

---

## 12. Decisions I need from you

1. **Platforms:** Android only, or iOS too? (Changes widget, health and notification work.)
2. **Goal:** portfolio/learning project, or a real Play Store release? (Changes how much of Phase 5 matters.)
3. **Monetisation:** free forever, or optional one-time "Pro"?
4. **Product name:** keep "HydroFlow"?
5. **State management:** stay with `provider` or move to Riverpod?
6. **Time budget:** hours per week? (I can then trim the roadmap to a realistic MVP.)
7. **Native folders:** received and audited (section 2.6). If you see manifest-merge warnings or a reminder test fails after adding the BUG-18 entries, send me the build output.
