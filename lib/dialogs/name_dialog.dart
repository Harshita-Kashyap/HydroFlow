import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/water_provider.dart';

void showNameDialog(BuildContext context) {
  final controller = TextEditingController();
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final dialogBg = isDark ? const Color(0xFF18222D) : Colors.white;
      final primaryText = isDark ? Colors.white : Colors.black87;
      final secondaryText =
          isDark ? const Color(0xFF94A3B8) : const Color(0xFF7B8A9A);
      final fieldFill =
          isDark ? const Color(0xFF223040) : const Color(0xFFF8FBFF);
      final borderColor =
          isDark ? const Color(0xFF314255) : const Color(0xFFE2EAF2);

      void saveName() {
        final name = controller.text.trim();

        if (name.isNotEmpty) {
          Provider.of<WaterProvider>(context, listen: false)
              .setUserName(name);
          Navigator.of(dialogContext).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Please enter your name"),
            ),
          );
        }
      }

      return AlertDialog(
        backgroundColor: dialogBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Text(
          "Welcome 👋",
          style: TextStyle(
            color: primaryText,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Let’s personalize your hydration experience.",
              style: TextStyle(
                color: secondaryText,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              style: TextStyle(color: primaryText),
              decoration: InputDecoration(
                hintText: "Enter your name",
                hintStyle: TextStyle(color: secondaryText),
                filled: true,
                fillColor: fieldFill,
                prefixIcon: Icon(
                  Icons.person_outline_rounded,
                  color: secondaryText,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF2F80ED),
                    width: 1.5,
                  ),
                ),
              ),
              onSubmitted: (_) => saveName(),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: saveName,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2F80ED),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                "Save",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}