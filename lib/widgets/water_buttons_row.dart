import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/water_provider.dart';
import 'motion.dart';

class WaterButtonsRow extends StatelessWidget {
  const WaterButtonsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final water = context.watch<WaterProvider>();
    final containers = water.waterContainers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ...List.generate(containers.length, (index) {
              final item = containers[index];

              return PressScale(
                  child: _WaterButton(
                emoji: item["emoji"] ?? "💧",
                label: item["label"] ?? "Custom",
                subtitle: item["subtitle"] ?? "Custom size",
                amount: item["amount"] ?? 250,
                onTap: () {
                  final int amount = item["amount"] ?? 250;
                  final provider = context.read<WaterProvider>();

                  HapticFeedback.lightImpact();
                  provider.addWater(amount);

                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 4),
                        content: Text('+${formatInt(amount)} ml added'),
                        action: SnackBarAction(
                          label: 'Undo',
                          onPressed: provider.undoLastAdd,
                        ),
                      ),
                    );
                },
                onLongPress: () {
                  _showEditContainerSheet(
                    context: context,
                    index: index,
                    existing: item,
                  );
                },
              ));
            }),
            _AddCustomButton(
              onTap: () {
                _showAddWaterSheet(context);
              },
            ),
          ],
        ),
      ],
    );
  }

  void _showAddWaterSheet(BuildContext context) {
    _showContainerFormSheet(
      context: context,
      title: "Add Water Option",
      buttonText: "Add Option",
      initialEmoji: "💧",
      initialLabel: "",
      initialSubtitle: "",
      initialAmount: "",
      onSave: ({
        required String emoji,
        required String label,
        required String subtitle,
        required int amount,
      }) {
        context.read<WaterProvider>().addWaterContainer(
              emoji: emoji,
              label: label,
              subtitle: subtitle,
              amount: amount,
            );
      },
    );
  }

  void _showEditContainerSheet({
    required BuildContext context,
    required int index,
    required Map<String, dynamic> existing,
  }) {
    _showContainerFormSheet(
      context: context,
      title: "Edit Water Option",
      buttonText: "Save Changes",
      initialEmoji: existing["emoji"] ?? "💧",
      initialLabel: existing["label"] ?? "",
      initialSubtitle: existing["subtitle"] ?? "",
      initialAmount: (existing["amount"] ?? 250).toString(),
      showDelete: true,
      onDelete: () {
        context.read<WaterProvider>().deleteWaterContainer(index);
      },
      onSave: ({
        required String emoji,
        required String label,
        required String subtitle,
        required int amount,
      }) {
        context.read<WaterProvider>().updateWaterContainer(
              index: index,
              emoji: emoji,
              label: label,
              subtitle: subtitle,
              amount: amount,
            );
      },
    );
  }

  void _showContainerFormSheet({
    required BuildContext context,
    required String title,
    required String buttonText,
    required String initialEmoji,
    required String initialLabel,
    required String initialSubtitle,
    required String initialAmount,
    required void Function({
      required String emoji,
      required String label,
      required String subtitle,
      required int amount,
    }) onSave,
    bool showDelete = false,
    VoidCallback? onDelete,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final emojiController = TextEditingController(text: initialEmoji);
    final labelController = TextEditingController(text: initialLabel);
    final subtitleController = TextEditingController(text: initialSubtitle);
    final amountController = TextEditingController(text: initialAmount);

    final sheetBg = isDark ? const Color(0xFF0F1720) : const Color(0xFFF8FBFF);
    final fieldBg = isDark ? const Color(0xFF223040) : Colors.white;
    final primaryText = isDark ? Colors.white : Colors.black87;
    final secondaryText =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF5B6B7B);
    final borderColor =
        isDark ? const Color(0xFF314255) : const Color(0xFFE3EAF2);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return AnimatedPadding(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: sheetBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF314255)
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Create or edit your own water tracking option.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: secondaryText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _CustomTextField(
                    controller: emojiController,
                    label: "Emoji",
                    hint: "Example: 🥤",
                    icon: Icons.emoji_emotions_outlined,
                    fieldBg: fieldBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                  ),
                  const SizedBox(height: 14),
                  _CustomTextField(
                    controller: labelController,
                    label: "Label",
                    hint: "Example: Large Glass",
                    icon: Icons.label_outline_rounded,
                    fieldBg: fieldBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                  ),
                  const SizedBox(height: 14),
                  _CustomTextField(
                    controller: subtitleController,
                    label: "Subtitle",
                    hint: "Example: My daily glass",
                    icon: Icons.notes_rounded,
                    fieldBg: fieldBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                  ),
                  const SizedBox(height: 14),
                  _CustomTextField(
                    controller: amountController,
                    label: "Amount",
                    hint: "Example: 300",
                    icon: Icons.local_drink_outlined,
                    keyboardType: TextInputType.number,
                    suffixText: "ml",
                    fieldBg: fieldBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    secondaryText: secondaryText,
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: const Color(0xFF2F80ED),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () {
                        final emoji = emojiController.text.trim();
                        final label = labelController.text.trim();
                        final subtitle = subtitleController.text.trim();
                        final amount = int.tryParse(amountController.text);

                        if (label.isEmpty || amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Please enter a valid label and amount",
                              ),
                            ),
                          );
                          return;
                        }

                        onSave(
                          emoji: emoji,
                          label: label,
                          subtitle: subtitle,
                          amount: amount,
                        );

                        Navigator.of(sheetContext).pop();
                      },
                      child: Text(
                        buttonText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (showDelete) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          onDelete?.call();
                          Navigator.of(sheetContext).pop();
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text("Delete Option"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFEB5757),
                          side: const BorderSide(
                            color: Color(0xFFEB5757),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaterButton extends StatelessWidget {
  final String emoji;
  final String label;
  final String subtitle;
  final int amount;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _WaterButton({
    required this.emoji,
    required this.label,
    required this.subtitle,
    required this.amount,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark ? const Color(0xFF18222D) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF243241) : const Color(0xFFE6EDF5);
    final iconBg = isDark ? const Color(0xFF223040) : const Color(0xFFEAF4FF);
    final amountBg =
        isDark ? const Color(0xFF223040) : const Color(0xFFF4F8FC);
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF5B6B7B);
    final amountColor =
        isDark ? const Color(0xFFDCEBFA) : const Color(0xFF4F5F70);

    return SizedBox(
      width: 108,
      child: Material(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 16,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor),
              boxShadow: isDark
                  ? []
                  : const [
                      BoxShadow(
                        color: Color(0x12000000),
                        blurRadius: 12,
                        offset: Offset(0, 5),
                      ),
                    ],
            ),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: subtitleColor,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: amountBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    "$amount ml",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: amountColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddCustomButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddCustomButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      width: 108,
      child: Material(
        color: isDark ? const Color(0xFF18222D) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            height: 166,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF314255)
                    : const Color(0xFFD7E2EE),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 34,
                  color: isDark
                      ? const Color(0xFF8EC5FF)
                      : const Color(0xFF2F80ED),
                ),
                const SizedBox(height: 12),
                Text(
                  "Custom",
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Add size",
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF5B6B7B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final Color fieldBg;
  final Color borderColor;
  final Color primaryText;
  final Color secondaryText;
  final TextInputType? keyboardType;
  final String? suffixText;

  const _CustomTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.fieldBg,
    required this.borderColor,
    required this.primaryText,
    required this.secondaryText,
    this.keyboardType,
    this.suffixText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      style: TextStyle(color: primaryText),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffixText,
        labelStyle: TextStyle(color: secondaryText),
        hintStyle: TextStyle(color: secondaryText),
        suffixStyle: TextStyle(
          color: secondaryText,
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: fieldBg,
        prefixIcon: Icon(icon, color: secondaryText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFF2F80ED),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}