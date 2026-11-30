import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../utils/water_facts.dart';

/// A dismissible daily water fact card.
/// Shows one fact per day, user can swipe to next, or dismiss for the day.
class WaterFactCard extends StatefulWidget {
  const WaterFactCard({super.key});

  @override
  State<WaterFactCard> createState() => _WaterFactCardState();
}

class _WaterFactCardState extends State<WaterFactCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;

  int _factIndex = 0;
  bool _dismissed = false;

  final Box _box = Hive.box('waterBox');
  static const _dismissedKey = 'factDismissedDate';
  static const _factIndexKey = 'factIndex';
  static const _factIndexDateKey = 'factIndexDate';

  @override
  void initState() {
    super.initState();

    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _slideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, 0),
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));

    _load();
  }

  void _load() {
    final today = _todayKey();
    final dismissedDate = _box.get(_dismissedKey, defaultValue: '');

    if (dismissedDate == today) {
      _dismissed = true;
      return;
    }

    // A manually chosen fact only lasts for the day it was chosen; after that
    // the daily rotation takes over again.
    final saved = _box.get(_factIndexKey);
    final savedDate = _box.get(_factIndexDateKey, defaultValue: '');
    if (saved is int && savedDate == today) {
      _factIndex = saved % WaterFacts.count;
    } else {
      final i = WaterFacts.facts.indexOf(WaterFacts.todaysFact());
      _factIndex = i < 0 ? 0 : i;
    }
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  void _dismiss() {
    _box.put(_dismissedKey, _todayKey());
    setState(() => _dismissed = true);
  }

  void _nextFact() async {
    await _slideCtrl.forward();
    setState(() {
      _factIndex = (_factIndex + 1) % WaterFacts.count;
      _box.put(_factIndexKey, _factIndex);
      _box.put(_factIndexDateKey, _todayKey());
    });
    _slideCtrl.reset();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    final fact = WaterFacts.factAt(_factIndex);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: _FactCardContent(
        fact: fact,
        isDark: isDark,
        factNumber: _factIndex + 1,
        total: WaterFacts.count,
        onDismiss: _dismiss,
        onNext: _nextFact,
      ),
    );
  }
}

class _FactCardContent extends StatelessWidget {
  final Map<String, String> fact;
  final bool isDark;
  final int factNumber;
  final int total;
  final VoidCallback onDismiss;
  final VoidCallback onNext;

  const _FactCardContent({
    required this.fact,
    required this.isDark,
    required this.factNumber,
    required this.total,
    required this.onDismiss,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF1A2E45), Color(0xFF0D1E30)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFEAF4FF), Color(0xFFF0F9FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2A4A6E).withOpacity(0.6)
              : const Color(0xFFBDD9FD),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Background emoji watermark
            Positioned(
              right: -10,
              bottom: -10,
              child: Text(
                fact['emoji'] ?? '💧',
                style: TextStyle(
                  fontSize: 80,
                  color: isDark
                      ? Colors.white.withOpacity(0.04)
                      : const Color(0xFF2F80ED).withOpacity(0.06),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header row ──
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F80ED).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Text('💧',
                                style: TextStyle(fontSize: 11)),
                            const SizedBox(width: 4),
                            Text(
                              'Did you know?',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFF7EC8FF)
                                    : const Color(0xFF2F80ED),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Category chip
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF243241)
                              : Colors.white.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          fact['category'] ?? '',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF7B8A9A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Dismiss X
                      GestureDetector(
                        onTap: onDismiss,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF243241)
                                : Colors.white.withOpacity(0.7),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF7B8A9A),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Fact text ──
                  Text(
                    fact['fact'] ?? '',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Footer: counter + next button ──
                  Row(
                    children: [
                      Text(
                        '$factNumber / $total facts',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF7B8A9A),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onNext,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2F80ED).withOpacity(
                                isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Text(
                                'Next fact',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? const Color(0xFF7EC8FF)
                                      : const Color(0xFF2F80ED),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: isDark
                                    ? const Color(0xFF7EC8FF)
                                    : const Color(0xFF2F80ED),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
