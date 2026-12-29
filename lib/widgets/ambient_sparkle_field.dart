import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

/// A quiet field of light behind a room.
///
/// Motion stays slow and sparse so the affirmation remains the thing a person
/// reads. Reduce Motion and widget tests paint a still field.
class AmbientSparkleField extends StatefulWidget {
  const AmbientSparkleField({
    super.key,
    this.night = false,
    this.density = 14,
  });

  /// Brighter cream and mint sparks for the black Stay screen.
  final bool night;
  final int density;

  @override
  State<AmbientSparkleField> createState() => _AmbientSparkleFieldState();
}

class _AmbientSparkleFieldState extends State<AmbientSparkleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift;
  late final List<_Spark> _sparks;

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 32),
    );
    final random = math.Random(widget.night ? 11 : 7);
    _sparks = List<_Spark>.generate(widget.density, (index) {
      return _Spark(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: 0.9 + random.nextDouble() * 1.6,
        speed: 0.04 + random.nextDouble() * 0.08,
        phase: random.nextDouble(),
        star: index % 7 == 0,
        colorIndex: random.nextInt(3),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  void _syncMotion() {
    final looping = ReduceMotion.loopingOf(context);
    if (looping && !_drift.isAnimating) {
      _drift.repeat();
    } else if (!looping && _drift.isAnimating) {
      _drift.stop();
      _drift.value = 0.18;
    } else if (!looping) {
      _drift.value = 0.18;
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = widget.night
        ? const [
            Color(0xFFFFF8F1),
            Color(0xFF8FE6D6),
            Color(0xFFD4CBFF),
          ]
        : [
            scheme.primary.withValues(alpha: 0.95),
            scheme.secondary.withValues(alpha: 0.95),
            const Color(0xFFFFF8F1),
          ];

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _drift,
        builder: (context, _) {
          return CustomPaint(
            painter: _SparklePainter(
              progress: _drift.value,
              sparks: _sparks,
              colors: colors,
              night: widget.night,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _Spark {
  const _Spark({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.phase,
    required this.star,
    required this.colorIndex,
  });

  final double x;
  final double y;
  final double size;
  final double speed;
  final double phase;
  final bool star;
  final int colorIndex;
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({
    required this.progress,
    required this.sparks,
    required this.colors,
    required this.night,
  });

  final double progress;
  final List<_Spark> sparks;
  final List<Color> colors;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final spark in sparks) {
      final drift = (progress * spark.speed) % 1.0;
      final x = ((spark.x + drift) % 1.0) * size.width;
      final wave = math.sin((progress + spark.phase) * math.pi * 2);
      final y = ((spark.y + wave * 0.018) % 1.0) * size.height;
      final twinkle = 0.55 +
          0.45 * (0.5 + 0.5 * math.sin((progress + spark.phase) * math.pi * 2));
      final alpha = (night ? 0.10 : 0.07) + twinkle * (night ? 0.28 : 0.16);
      final color =
          colors[spark.colorIndex].withValues(alpha: alpha.clamp(0.0, 1.0));
      paint.color = color;

      if (spark.star) {
        _drawStar(canvas, Offset(x, y), spark.size * 2.1, paint);
      } else {
        canvas.drawCircle(Offset(x, y), spark.size, paint);
        paint.color = color.withValues(alpha: (alpha * 0.35).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(x, y), spark.size * 2.4, paint);
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius * 0.28, center.dy - radius * 0.28)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + radius * 0.28, center.dy + radius * 0.28)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius * 0.28, center.dy + radius * 0.28)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - radius * 0.28, center.dy - radius * 0.28)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.night != night ||
        oldDelegate.colors != colors;
  }
}
