import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../models/medicine.dart';
import '../providers/medicine_provider.dart';
import '../widgets/medicine_widgets.dart';
import '../widgets/motion.dart';

/// Add a medicine, or edit/delete [existing].
Future<void> showMedicineSheet(BuildContext context, {Medicine? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MedicineSheet(existing: existing),
  );
}

class _MedicineSheet extends StatefulWidget {
  const _MedicineSheet({this.existing});

  final Medicine? existing;

  @override
  State<_MedicineSheet> createState() => _MedicineSheetState();
}

class _MedicineSheetState extends State<_MedicineSheet> {
  late final TextEditingController _name;
  late final TextEditingController _dose;
  late List<String> _times;
  late Set<int> _days;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    _name = TextEditingController(text: m?.name ?? '');
    _dose = TextEditingController(text: m?.dose ?? '');
    _times = [...(m?.times ?? const ['08:00'])];
    _days = {...(m?.weekdays ?? const <int>[])};
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    if (_times.length >= kMaxTimesPerMedicine) return;

    final minutes = _times.isEmpty ? 8 * 60 : minutesOfTime(_times.last) + 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60),
    );
    if (picked == null || !mounted) return;

    final time = timeOfMinutes(picked.hour * 60 + picked.minute);
    if (_times.contains(time)) return;

    setState(() {
      _times = [..._times, time]
        ..sort((a, b) => minutesOfTime(a).compareTo(minutesOfTime(b)));
      _error = null;
    });
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter the medicine name');
      return;
    }
    if (_times.isEmpty) {
      setState(() => _error = 'Add at least one time');
      return;
    }

    final provider = context.read<MedicineProvider>();
    final navigator = Navigator.of(context);
    final days = _days.length == 7 ? <int>[] : _days.toList();
    final existing = widget.existing;

    HapticFeedback.mediumImpact();
    if (existing == null) {
      await provider.add(
        name: name,
        dose: _dose.text,
        times: _times,
        weekdays: days,
      );
    } else {
      await provider.update(
        existing.copyWith(
          name: name,
          dose: _dose.text,
          times: _times,
          weekdays: days,
        ),
      );
    }

    if (navigator.canPop()) navigator.pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;

    final provider = context.read<MedicineProvider>();
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${existing.name}?'),
        content: const Text('Its reminders and today\'s checklist entries will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await provider.remove(existing.id);
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.border,
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _editing ? 'Edit medicine' : 'Add medicine',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 18),
              _field(c, _name, 'Name', 'e.g. Vitamin D', autofocus: !_editing),
              const SizedBox(height: 12),
              _field(c, _dose, 'Dose or note (optional)', 'e.g. 1 tablet after food'),
              const SizedBox(height: 20),
              Text(
                'Times',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _times)
                    InputChip(
                      label: Text(formatDoseTime(context, t)),
                      onDeleted: _times.length > 1
                          ? () => setState(() => _times = _times.where((x) => x != t).toList())
                          : null,
                      deleteButtonTooltipMessage: 'Remove this time',
                    ),
                  if (_times.length < kMaxTimesPerMedicine)
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add time'),
                      onPressed: _addTime,
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Days',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var d = 1; d <= 7; d++)
                    _DayCircle(
                      letter: 'MTWTFSS'[d - 1],
                      label: const [
                        'Monday', 'Tuesday', 'Wednesday', 'Thursday',
                        'Friday', 'Saturday', 'Sunday',
                      ][d - 1],
                      selected: _days.contains(d),
                      onTap: () => setState(() {
                        _days = _days.contains(d)
                            ? (_days.toSet()..remove(d))
                            : (_days.toSet()..add(d));
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _days.isEmpty || _days.length == 7
                    ? 'Every day'
                    : Medicine(id: 0, name: '', times: const [], weekdays: _days.toList())
                        .daysLabel,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: _error == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.danger,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: PressScale(
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.medicine,
                      foregroundColor: c.onMedicine,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Text(
                      _editing ? 'Save changes' : 'Add medicine',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              if (_editing) ...[
                const SizedBox(height: 6),
                Center(
                  child: TextButton.icon(
                    onPressed: _delete,
                    icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                    label: Text('Delete', style: TextStyle(color: c.danger)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    AppColors c,
    TextEditingController controller,
    String label,
    String hint, {
    bool autofocus = false,
  }) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      textCapitalization: TextCapitalization.sentences,
      maxLength: 60,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        filled: true,
        fillColor: c.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c.medicine, width: 2),
        ),
      ),
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? c.medicine : c.card,
            border: Border.all(color: selected ? c.medicine : c.border),
          ),
          child: Text(
            letter,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? c.onMedicine : c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
