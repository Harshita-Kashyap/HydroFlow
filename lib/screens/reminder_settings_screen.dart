import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/water_provider.dart';
import '../services/notification_service.dart';

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() =>
      _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  late bool _reminderOn;
  late String _reminderMode;
  late List<String> _customTimes;

  @override
  void initState() {
    super.initState();
    final water = Provider.of<WaterProvider>(context, listen: false);
    _reminderOn = water.reminderOn;
    _reminderMode = water.reminderMode;
    _customTimes = List<String>.from(water.customTimes);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked == null) return;

    final hour = picked.hour.toString().padLeft(2, '0');
    final minute = picked.minute.toString().padLeft(2, '0');
    final formatted = '$hour:$minute';

    if (_customTimes.contains(formatted)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This time is already added'),
        ),
      );
      return;
    }

    setState(() {
      _customTimes.add(formatted);
      _customTimes.sort();
    });
  }

  void _removeTime(int index) {
    setState(() {
      _customTimes.removeAt(index);
    });
  }

  String _formatTo12Hour(String time24) {
    final parts = time24.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final time = TimeOfDay(hour: hour, minute: minute);
    return MaterialLocalizations.of(context).formatTimeOfDay(
      time,
      alwaysUse24HourFormat: false,
    );
  }

  Future<void> _saveSettings() async {
    final water = Provider.of<WaterProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    // 1) Validate before touching anything.
    if (_reminderOn && _reminderMode == 'custom' && _customTimes.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please add at least one custom time')),
      );
      return;
    }

    // 2) Cancel only reminder notifications, then schedule (asks permission).
    await NotificationService.cancelReminders();

    var scheduled = true;
    if (_reminderOn) {
      scheduled = _reminderMode == 'hourly'
          ? await NotificationService.scheduleHourlyNotification()
          : await NotificationService.scheduleCustomTimeNotifications(
              _customTimes,
            );
    }

    if (!mounted) return;

    // 3) Persist only what is true: if permission was refused, reminders are OFF.
    if (_reminderOn && !scheduled) {
      water.toggleReminder(false);
      setState(() => _reminderOn = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notification permission was not granted, so reminders are off. '
            'You can allow notifications in your phone settings.',
          ),
        ),
      );
      return;
    }

    water.toggleReminder(_reminderOn);
    water.setReminderMode(_reminderMode);
    water.setCustomTimes(_customTimes);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF7B8A9A);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Reminder Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              "Manage when and how you want hydration reminders.",
              style: TextStyle(
                fontSize: 14,
                color: secondaryTextColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              context: context,
              child: Row(
                children: [
                  _buildLeadingIcon(
                    bgColor: isDark
                        ? const Color(0xFF223040)
                        : const Color(0xFFEAF4FF),
                    iconColor: const Color(0xFF2F80ED),
                    icon: Icons.notifications_active_outlined,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Enable reminders',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Turn hydration notifications on or off',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _reminderOn,
                    onChanged: (value) {
                      setState(() {
                        _reminderOn = value;
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildCard(
              context: context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reminder Mode',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose a schedule style that works best for you.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildOptionTile(
                    context: context,
                    title: 'Every hour',
                    subtitle: 'Simple recurring reminders each hour',
                    selected: _reminderMode == 'hourly',
                    icon: Icons.schedule,
                    onTap: () {
                      setState(() {
                        _reminderMode = 'hourly';
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildOptionTile(
                    context: context,
                    title: 'Specific times',
                    subtitle: 'Choose exact reminder times during the day',
                    selected: _reminderMode == 'custom',
                    icon: Icons.access_time,
                    onTap: () {
                      setState(() {
                        _reminderMode = 'custom';
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (_reminderMode == 'custom')
              _buildCard(
                context: context,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Custom Times',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add the times when you want to be reminded.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.add_alarm_rounded),
                        label: const Text('Add Time'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? const Color(0xFFDCEBFA)
                              : const Color(0xFF2F80ED),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF314255)
                                : const Color(0xFFD7E2EE),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_customTimes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF223040)
                              : const Color(0xFFF7FAFD),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'No custom times added yet.',
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 13.5,
                          ),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: List.generate(_customTimes.length, (index) {
                          final time = _customTimes[index];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF223040)
                                  : const Color(0xFFEAF4FF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF314255)
                                    : const Color(0xFFD9E8FA),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: Color(0xFF2F80ED),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatTo12Hour(time),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () => _removeTime(index),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 24),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2F80ED),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  'Save Reminder Settings',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18222D) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: const Color(0xFF243241))
            : null,
        boxShadow: isDark
            ? []
            : const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _buildLeadingIcon({
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
  }) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: iconColor),
    );
  }

  Widget _buildOptionTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool selected,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tileBg = selected
        ? (isDark ? const Color(0xFF223040) : const Color(0xFFEAF4FF))
        : (isDark ? const Color(0xFF1D2833) : const Color(0xFFF8FBFF));

    final borderColor = selected
        ? (isDark ? const Color(0xFF3C5B7A) : const Color(0xFFBFD9FB))
        : (isDark ? const Color(0xFF2B3948) : const Color(0xFFE2EAF2));

    final titleColor = selected
        ? (isDark ? const Color(0xFF9FD0FF) : const Color(0xFF1B4F9C))
        : (isDark ? Colors.white : Colors.black87);

    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF7B8A9A);

    final iconColor = selected
        ? const Color(0xFF2F80ED)
        : subtitleColor;

    return Material(
      color: tileBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: subtitleColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              RadioGroup<bool>(
                groupValue: selected,
                onChanged: (_) => onTap(),
                child: const Radio<bool>(value: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}