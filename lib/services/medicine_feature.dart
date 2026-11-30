import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../providers/water_provider.dart';
import 'notification_service.dart';

/// Turns the optional Medicine feature on or off from anywhere (Settings,
/// onboarding). Turning it off hides the tab and cancels its reminders but
/// keeps the data, so switching it back on restores everything.
Future<void> setMedicineFeature(BuildContext context, bool enabled) async {
  final water = context.read<WaterProvider>();
  final medicine = context.read<MedicineProvider>();
  final messenger = ScaffoldMessenger.of(context);

  if (enabled) {
    final granted = await NotificationService.requestNotificationPermission();
    water.setMedicineEnabled(true);
    await medicine.rescheduleAll();

    if (!granted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off, so you will not get alerts, '
            'but the daily checklist still works.',
          ),
        ),
      );
    }
  } else {
    water.setMedicineEnabled(false);
    await medicine.cancelAllReminders();

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Medicine hidden. Your medicines are kept if you turn it back on.'),
      ),
    );
  }
}
