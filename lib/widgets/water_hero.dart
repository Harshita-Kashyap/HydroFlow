import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/format.dart';
import 'motion.dart';

/// Home-screen hero: an animated glass that fills with water as you drink,
/// next to the big percentage and a one-line status.
class WaterHero extends StatefulWidget {
  const WaterHero({super.key, required this.consumed, required this.goal});

  final int consumed;
  final int goal;

  @override
  State<WaterHero> createState() => _WaterHeroState();
}

class _WaterHeroState extends State<WaterHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave;

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Gentle, endless waves, unless the user asked to reduce motion.
    if (reduceMotion(context)) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  double get _level {
    if (widget.goal <= 0) return 0;
    return (widget.consumed / widget.goal).clamp(0.0, 1.0).toDouble();
  }

  int get _percent {
    if (widget.goal <= 0) return 0;
    return (widget.consumed * 100 / widget.goal).round();
  }

  bool get _goalMet => widget.goal > 0 && widget.consumed >= widget.goal;

  /// Compares progress with an even pace between 08:00 and 22:00.
  String? _paceLabel() {
    if (_goalMet || widget.goal <= 0) return null;
    final now = DateTime.now();
    final minutes = now.hour * 60 + now.minute;
    if (minutes < 8 * 60 || minutes >= 22 * 60) return null;

    final expected = widget.goal * (minutes - 8 * 60) / (14 * 60);
    return widget.consumed >= expected ? 'On pace' : 'A little behind';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pace = _paceLabel();

    final String status;
    if (_goalMet) {
      status = widget.consumed > widget.goal
          ? '+${formatInt(widget.consumed - widget.goal)} ml over your goal'
          : 'Goal reached 🎉';
    } else {
      status = '${formatInt(widget.goal - widget.consumed)} ml to go';
    }

    return Semantics(
      container: true,
      label: 'Today you drank ${formatInt(widget.consumed)} of '
          '${formatInt(widget.goal)} millilitres, $_percent percent. $status',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: c.border),
          boxShadow: c.cardShadow,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              height: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: _level),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, level, _) {
                  return AnimatedBuilder(
                    animation: _wave,
                    builder: (context, _) => CustomPaint(
                      painter: _GlassPainter(
                        level: level,
                        t: _wave.value,
                        top: c.waterTop,
                        bottom: c.waterBottom,
                        outline: c.isDark
                            ? const Color(0xFF3A4D63)
                            : const Color(0xFFCFE0F2),
                        tint: c.isDark
                            ? const Color(0xFF1B2B3D)
                            : const Color(0xFFF1F7FE),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Today",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  AnimatedCount(
                    value: _percent,
                    suffix: '%',
                    style: TextStyle(
                      fontSize: 42,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatInt(widget.consumed)} / ${formatInt(widget.goal)} ml',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      key: ValueKey(status),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _goalMet ? c.successSoft : c.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _goalMet ? c.success : c.accent,
                        ),
                      ),
                    ),
                  ),
                  if (pace != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      pace,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: pace == 'On pace' ? c.success : c.warning,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter({
    required this.level,
    required this.t,
    required this.top,
    required this.bottom,
    required this.outline,
    required this.tint,
  });

  final double level; // 0..1
  final double t; // wave position 0..1
  final Color top;
  final Color bottom;
  final Color outline;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(34),
    );

    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawRRect(shape, Paint()..color = tint);

    final visibleLevel = level.clamp(0.0, 0.97).toDouble();
    final waterY = size.height * (1 - visibleLevel);
    final phase = t * 2 * math.pi;

    if (visibleLevel > 0.005) {
      // Back wave (lighter), then front wave (gradient).
      _wave(
        canvas,
        size,
        waterY,
        amplitude: 5,
        phase: phase * 1.4 + 1.6,
        paint: Paint()..color = top.withValues(alpha: 0.45),
      );

      final frontPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(
          Rect.fromLTWH(0, waterY - 8, size.width, size.height - waterY + 8),
        );
      _wave(
        canvas,
        size,
        waterY,
        amplitude: 7,
        phase: phase,
        paint: frontPaint,
      );

      // A few bubbles rising through the water.
      if (visibleLevel > 0.12) {
        final bubble = Paint()..color = Colors.white.withValues(alpha: 0.35);
        for (var i = 0; i < 4; i++) {
          final progress = (t + i * 0.25) % 1.0;
          final x = size.width * (0.2 + 0.2 * i) +
              math.sin(phase + i * 1.7) * 4;
          final y = size.height - progress * (size.height - waterY - 6);
          canvas.drawCircle(Offset(x, y), 2.0 + (i % 2) * 1.5, bubble);
        }
      }
    }

    canvas.restore();

    canvas.drawRRect(
      shape.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = outline,
    );
  }

  void _wave(
    Canvas canvas,
    Size size,
    double y, {
    required double amplitude,
    required double phase,
    required Paint paint,
  }) {
    final path = Path()..moveTo(0, size.height);
    path.lineTo(0, y);
    for (double x = 0; x <= size.width; x += 2) {
      final dy = math.sin((x / size.width) * 2 * math.pi + phase) * amplitude;
      path.lineTo(x, y + dy);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassPainter old) =>
      old.level != level || old.t != t || old.top != top || old.bottom != bottom;
}
