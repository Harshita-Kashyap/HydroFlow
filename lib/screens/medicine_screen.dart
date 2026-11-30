import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../models/medicine.dart';
import '../providers/medicine_provider.dart';
import '../sheets/medicine_sheet.dart';
import '../widgets/medicine_widgets.dart';
import '../widgets/motion.dart';

class MedicineScreen extends StatelessWidget {
  const MedicineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final medicine = context.watch<MedicineProvider>();
    final doses = medicine.todayDoses;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Medicine', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: c.bg,
      ),
      floatingActionButton: medicine.canAddMore
          ? FloatingActionButton.extended(
              onPressed: () => showMedicineSheet(context),
              backgroundColor: c.medicine,
              foregroundColor: c.onMedicine,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add medicine'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          if (!medicine.hasMedicines)
            FadeSlideIn(child: _EmptyState(onAdd: () => showMedicineSheet(context)))
          else ...[
            FadeSlideIn(child: _SummaryCard(medicine: medicine)),
            const SizedBox(height: 22),
            if (doses.isEmpty)
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: _InfoCard(
                  text: 'Nothing is scheduled for today. Your medicines are listed below.',
                ),
              )
            else
              ..._groupedDoses(context, doses, medicine),
            const SizedBox(height: 14),
            FadeSlideIn(
              delay: const Duration(milliseconds: 160),
              child: _SectionTitle('My medicines'),
            ),
            const SizedBox(height: 10),
            for (final m in medicine.medicines) _MedicineRow(medicine: m),
          ],
          const SizedBox(height: 18),
          Text(
            'HydroFlow only reminds you and keeps a checklist. It does not give '
            'medical advice: follow your doctor\'s or pharmacist\'s instructions. '
            'Reminders can arrive a few minutes late.',
            style: TextStyle(fontSize: 12.5, height: 1.45, color: c.textSecondary),
          ),
        ],
      ),
    );
  }

  List<Widget> _groupedDoses(
    BuildContext context,
    List<DoseItem> doses,
    MedicineProvider provider,
  ) {
    const groups = [
      ('Morning', '🌅', 0, 12 * 60),
      ('Afternoon', '☀️', 12 * 60, 17 * 60),
      ('Evening', '🌇', 17 * 60, 21 * 60),
      ('Night', '🌙', 21 * 60, 24 * 60),
    ];

    final widgets = <Widget>[];
    var index = 0;
    for (final g in groups) {
      final items = doses.where((d) => d.minutes >= g.$3 && d.minutes < g.$4).toList();
      if (items.isEmpty) continue;

      widgets.add(
        FadeSlideIn(
          delay: Duration(milliseconds: 80 + index * 60),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 4),
            child: _SectionTitle('${g.$2}  ${g.$1}'),
          ),
        ),
      );
      for (final d in items) {
        widgets.add(
          FadeSlideIn(
            delay: Duration(milliseconds: 100 + index * 60),
            child: _DoseTile(dose: d, provider: provider),
          ),
        );
      }
      index++;
    }
    return widgets;
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: c.textPrimary,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 14, height: 1.4, color: c.textSecondary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      decoration: BoxDecoration(
        color: c.medicineSoft,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          const Text('💊', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 14),
          Text(
            'No medicines yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add a medicine to get reminders and a simple daily checklist.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, height: 1.45, color: c.textSecondary),
          ),
          const SizedBox(height: 20),
          PressScale(
            child: FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: c.medicine,
                foregroundColor: c.onMedicine,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add your first medicine'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.medicine});

  final MedicineProvider medicine;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final total = medicine.totalToday;
    final taken = medicine.takenToday;
    final progress = total == 0 ? 0.0 : taken / total;
    final next = medicine.nextDose;

    final String line;
    if (total == 0) {
      line = 'Nothing scheduled today';
    } else if (next == null) {
      line = 'All done for today 🎉';
    } else {
      line = 'Next: ${next.medicine.name} at ${formatDoseTime(context, next.time)}';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.medicineSoft,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            height: 76,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 9,
                      strokeCap: StrokeCap.round,
                      backgroundColor: c.card,
                      color: c.medicine,
                    ),
                  ),
                  Text(
                    '${(value * 100).round()}%',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's medicine",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$taken of $total taken',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    line,
                    key: ValueKey(line),
                    style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoseTile extends StatelessWidget {
  const _DoseTile({required this.dose, required this.provider});

  final DoseItem dose;
  final MedicineProvider provider;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final now = DateTime.now();
    final overdue = !dose.taken && dose.minutes + 30 < now.hour * 60 + now.minute;

    final String status;
    final Color statusColor;
    if (dose.taken) {
      status = 'Taken';
      statusColor = c.success;
    } else if (overdue) {
      status = 'Overdue';
      statusColor = c.warning;
    } else {
      status = 'Upcoming';
      statusColor = c.textSecondary;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressScale(
        child: Semantics(
          button: true,
          label: '${dose.medicine.name}, ${formatDoseTime(context, dose.time)}, $status',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              dose.taken ? HapticFeedback.selectionClick() : HapticFeedback.mediumImpact();
              provider.toggleDose(dose.medicine.id, dose.time);
            },
            onLongPress: () => showMedicineSheet(context, existing: dose.medicine),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: dose.taken ? c.successSoft : c.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: dose.taken ? c.success.withValues(alpha: 0.4) : c.border),
                boxShadow: dose.taken ? const [] : c.cardShadow,
              ),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      dose.taken
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(dose.taken),
                      size: 32,
                      color: dose.taken ? c.success : c.medicine,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dose.medicine.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                            decoration: dose.taken ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            formatDoseTime(context, dose.time),
                            if (dose.medicine.dose.isNotEmpty) dose.medicine.dose,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedicineRow extends StatelessWidget {
  const _MedicineRow({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final times = medicine.times.map((t) => formatDoseTime(context, t)).join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showMedicineSheet(context, existing: medicine),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.medicineSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text('💊', style: TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicine.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$times · ${medicine.daysLabel}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.edit_outlined, size: 20, color: c.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
