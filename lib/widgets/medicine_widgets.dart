import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../models/medicine.dart';
import '../providers/medicine_provider.dart';
import '../providers/water_provider.dart';
import 'motion.dart';

/// "08:30" -> "8:30 AM" or "08:30", following the phone's 12/24-hour setting.
String formatDoseTime(BuildContext context, String time) {
  final minutes = minutesOfTime(time);
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  );
}

/// Home-screen card: the next medicine to take (one tap to tick it), or a
/// friendly "all done". Hidden unless the Medicine feature is on and the user
/// has added at least one medicine.
class NextDoseCard extends StatelessWidget {
  const NextDoseCard({super.key});

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<WaterProvider, bool>((w) => w.medicineEnabled);
    if (!enabled) return const SizedBox.shrink();

    final medicine = context.watch<MedicineProvider>();
    if (medicine.totalToday == 0) return const SizedBox.shrink();

    final c = AppColors.of(context);
    final next = medicine.nextDose;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: Container(
          key: ValueKey(next == null ? 'done' : '${next.medicine.id}@${next.time}'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: next == null ? c.successSoft : c.medicineSoft,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Text(next == null ? '✅' : '💊', style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: next == null
                    ? Text(
                        'All medicine taken today',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.success,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Next: ${next.medicine.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              formatDoseTime(context, next.time),
                              if (next.medicine.dose.isNotEmpty) next.medicine.dose,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: c.textSecondary),
                          ),
                        ],
                      ),
              ),
              if (next != null)
                PressScale(
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      medicine.toggleDose(next.medicine.id, next.time);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: c.medicine,
                      foregroundColor: c.onMedicine,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Taken'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
