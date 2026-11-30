import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/medicine.dart';
import '../providers/water_provider.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Notification ids
  static const int _hourlyId = 10;
  static const int _customBaseId = 100;
  static const int _customMaxCount = 50;

  // Hydration reminders do not need to-the-minute precision, so inexact
  // alarms are used: no special permission, no Play Store exact-alarm review.
  // (They can arrive a few minutes late when the phone is dozing.)
  static const AndroidScheduleMode _scheduleMode =
      AndroidScheduleMode.inexactAllowWhileIdle;

  static const AndroidNotificationDetails _androidNotificationDetails =
      AndroidNotificationDetails(
    'water_channel',
    'Water Reminder',
    channelDescription: 'Water reminders',
    importance: Importance.max,
    priority: Priority.high,
  );

  static const NotificationDetails _notificationDetails =
      NotificationDetails(android: _androidNotificationDetails);

  // Medicine reminders use their own channel so they can be muted separately.
  static const AndroidNotificationDetails _medicineAndroidDetails =
      AndroidNotificationDetails(
    'medicine_channel',
    'Medicine reminders',
    channelDescription: 'Reminders to take your medicine',
    importance: Importance.max,
    priority: Priority.high,
  );

  static const NotificationDetails _medicineDetails =
      NotificationDetails(android: _medicineAndroidDetails);

  // INIT
  static Future<void> init() async {
    tz.initializeTimeZones();
    await _configureLocalTimeZone();

    // Monochrome status-bar icon: android/app/src/main/res/drawable/ic_stat_water.xml
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('ic_stat_water');

    const DarwinInitializationSettings iosInit =
        DarwinInitializationSettings();

    const WindowsInitializationSettings windowsInit =
        WindowsInitializationSettings(
      appName: 'Water Reminder',
      appUserModelId: 'water_reminder_app',
      guid: 'd9b2d63e-1c4a-4b3d-9f2c-123456789abc',
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
      windows: windowsInit,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {},
    );
  }

  // Without this, tz.local stays UTC and reminders fire at the wrong hour (BUG-01).
  static Future<void> _configureLocalTimeZone() async {
    try {
      final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Keep the package default (UTC) if the platform cannot report a zone.
    }
  }

  /// Name of the zone used for scheduling (handy when debugging BUG-01).
  static String get localZoneName => tz.local.name;

  // REQUEST NORMAL NOTIFICATION PERMISSION (ANDROID 13+)
  static Future<bool> requestNotificationPermission() async {
    if (!Platform.isAndroid) return true;

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    final granted = await androidPlugin?.requestNotificationsPermission();
    return granted ?? false;
  }

  // INSTANT NOTIFICATION
  static Future<void> showNotification() async {
    await _plugin.show(
      id: 0,
      title: "💧 Drink Water",
      body: "Stay hydrated!",
      notificationDetails: _notificationDetails,
    );
  }

  // HOURLY REMINDER
  static Future<bool> scheduleHourlyNotification() async {
    if (Platform.isWindows) {
      await _plugin.show(
        id: _hourlyId,
        title: "💧 Hourly Reminder",
        body: "Windows does not support repeating exact alarms.",
        notificationDetails: _notificationDetails,
      );
      return true;
    }

    final notificationGranted = await requestNotificationPermission();
    if (!notificationGranted) return false;

    await _plugin.periodicallyShow(
      id: _hourlyId,
      title: "💧 Drink Water",
      body: "It’s time to hydrate",
      repeatInterval: RepeatInterval.hourly,
      notificationDetails: _notificationDetails,
      androidScheduleMode: _scheduleMode,
    );

    return true;
  }

  // CUSTOM TIMES (HH:mm format, e.g. 08:30, 13:00, 21:15)
  static Future<bool> scheduleCustomTimeNotifications(List<String> times) async {
    if (Platform.isWindows) {
      await _plugin.show(
        id: 20,
        title: "💧 Custom Reminder",
        body: "Custom-time exact reminders are not supported on Windows.",
        notificationDetails: _notificationDetails,
      );
      return true;
    }

    final notificationGranted = await requestNotificationPermission();
    if (!notificationGranted) return false;

    await _scheduleCustomTimes(times);
    return true;
  }

  // Schedules without asking for permission (used when re-syncing at app start).
  static Future<void> _scheduleCustomTimes(List<String> times) async {
    await cancelCustomTimeNotifications();

    for (int i = 0; i < times.length && i < _customMaxCount; i++) {
      final parts = times[i].split(':');
      if (parts.length != 2) continue;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);

      if (hour == null || minute == null) continue;

      final scheduledDate = _nextInstanceOfTime(hour, minute);

      await _plugin.zonedSchedule(
        id: _customBaseId + i,
        title: "💧 Water Reminder",
        body: "Time to drink water!",
        scheduledDate: scheduledDate,
        notificationDetails: _notificationDetails,
        androidScheduleMode: _scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  /// Re-registers custom-time reminders. Call at app start so they follow
  /// timezone and daylight-saving changes. Never prompts the user.
  static Future<void> resyncReminders(WaterProvider water) async {
    if (!water.reminderOn || Platform.isWindows) return;

    try {
      if (water.reminderMode == 'custom') {
        await _scheduleCustomTimes(water.customTimes);
      }
    } catch (_) {
      // Best effort only; the user can re-save in Reminder Settings.
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduled.isBefore(now)) {
      // Calendar arithmetic, so a daylight-saving change cannot shift the time.
      scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }

    return scheduled;
  }

  // CANCEL ONLY CUSTOM-TIME IDS
  static Future<void> cancelCustomTimeNotifications() async {
    for (int i = 0; i < _customMaxCount; i++) {
      await _plugin.cancel(id: _customBaseId + i);
    }
  }

  // CANCEL ONLY REMINDERS (hourly + custom), not every notification (BUG-07)
  static Future<void> cancelReminders() async {
    await _plugin.cancel(id: _hourlyId);
    await cancelCustomTimeNotifications();
  }

  // CANCEL ALL
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  // ------------------------------------------------------------------ MEDICINE
  // Each medicine owns 100 notification ids: 10000 + id * 100 ... + 99.
  static int _medicineBaseId(int medicineId) =>
      10000 + (medicineId % 20000) * 100;

  /// Cancels all reminders of one medicine.
  static Future<void> cancelMedicine(int medicineId) async {
    final base = _medicineBaseId(medicineId);
    for (int i = 0; i < 100; i++) {
      await _plugin.cancel(id: base + i);
    }
  }

  /// (Re)schedules a medicine's reminders: daily, or on the chosen weekdays.
  /// Uses inexact alarms, so a reminder can arrive a few minutes late.
  static Future<void> scheduleMedicine(Medicine medicine) async {
    if (Platform.isWindows) return;

    await cancelMedicine(medicine.id);

    final base = _medicineBaseId(medicine.id);
    final body = medicine.dose.trim().isEmpty
        ? 'Time to take your medicine'
        : medicine.dose.trim();

    var slot = 0;
    for (final time in medicine.times) {
      final minutes = minutesOfTime(time);
      final hour = minutes ~/ 60;
      final minute = minutes % 60;

      if (medicine.isEveryDay) {
        if (slot >= 100) break;
        await _plugin.zonedSchedule(
          id: base + slot++,
          title: '💊 ${medicine.name}',
          body: body,
          scheduledDate: _nextInstanceOfTime(hour, minute),
          notificationDetails: _medicineDetails,
          androidScheduleMode: _scheduleMode,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } else {
        for (final weekday in medicine.weekdays) {
          if (slot >= 100) break;
          await _plugin.zonedSchedule(
            id: base + slot++,
            title: '💊 ${medicine.name}',
            body: body,
            scheduledDate: _nextInstanceOfWeekday(weekday, hour, minute),
            notificationDetails: _medicineDetails,
            androidScheduleMode: _scheduleMode,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    }
  }

  static tz.TZDateTime _nextInstanceOfWeekday(
    int weekday,
    int hour,
    int minute,
  ) {
    var date = _nextInstanceOfTime(hour, minute);
    for (int i = 0; i < 8 && date.weekday != weekday; i++) {
      date = tz.TZDateTime(
        tz.local,
        date.year,
        date.month,
        date.day + 1,
        hour,
        minute,
      );
    }
    return date;
  }

  // SMART NOTIFY
  static Future<void> smartNotify(WaterProvider water) async {
    if (!water.reminderOn) return;
    if (!water.shouldSendReminder()) return;

    await showNotification();
  }
}
