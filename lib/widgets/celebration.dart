import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';

/// A short burst of confetti, shown once when the daily goal is reached.
/// Put it in a Stack above the screen; it ignores touches and calls
/// [onFinished] when done.
class GoalCelebration extends StatefulWidget {
  const GoalCelebration({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<GoalCelebration> createState() => _GoalCelebrationState();
}

class _GoalCelebrationState extends State<GoalCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;
  bool _finishedForReducedMotion = false;

  static const _colors = [
    Color(0xFF2F80ED),
    Color(0xFF6CB8FF),
    Color(0xFF27AE60),
    Color(0xFFF2C94C),
    Color(0xFFBB6BD9),
    Color(0xFFEB5757),
  ];

  @override
  void initState() {
    super.initState();

    final random = math.Random(42);
    _particles = List.generate(70, (i) {
      return _Particle(
        angle: -math.pi / 2 + (random.nextDouble() - 0.5) * math.pi * 1.3,
        speed: 260 + random.nextDouble() * 420,
        size: 5 + random.nextDouble() * 6,
        spin: (random.nextDouble() - 0.5) * 10,
        color: _colors[i % _colors.length],
        round: i % 3 == 0,
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward().whenComplete(() {
        if (mounted) widget.onFinished();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) {
      if (!_finishedForReducedMotion) {
        _finishedForReducedMotion = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onFinished();
        });
      }
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => SizedBox.expand(
          child: CustomPaint(
            painter: _ConfettiPainter(_particles, _controller.value),
          ),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.spin,
    required this.color,
    required this.round,
  });

  final double angle;
  final double speed;
  final double size;
  final double spin;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.particles, this.t);

  final List<_Particle> particles;
  final double t; // 0..1

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.32);
    final seconds = t * 1.8;
    final fade = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3).clamp(0.0, 1.0);

    for (final p in particles) {
      final x = origin.dx + math.cos(p.angle) * p.speed * seconds;
      final y = origin.dy +
          math.sin(p.angle) * p.speed * seconds +
          0.5 * 900 * seconds * seconds;

      final paint = Paint()..color = p.color.withValues(alpha: fade.toDouble());

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * seconds);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
