import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

/// Breathing halo and a light sweep around an affirmation card.
class AffirmationGlow extends StatefulWidget {
  const AffirmationGlow({
    super.key,
    required this.child,
    required this.line,
    this.favoriteBurst = 0,
  });

  final Widget child;
  final String line;

  /// Increments when the user favorites the line, which plays a short burst.
  final int favoriteBurst;

  @override
  State<AffirmationGlow> createState() => _AffirmationGlowState();
}

class _AffirmationGlowState extends State<AffirmationGlow>
    with TickerProviderStateMixin {
  late final AnimationController _breath;
  late final AnimationController _sheen;
  late final AnimationController _burst;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    _sheen = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _burst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playSheen();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreath();
  }

  @override
  void didUpdateWidget(covariant AffirmationGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.line != widget.line) {
      _playSheen();
    }
    if (oldWidget.favoriteBurst != widget.favoriteBurst &&
        widget.favoriteBurst > 0 &&
        !ReduceMotion.of(context)) {
      _burst.forward(from: 0);
    }
  }

  void _syncBreath() {
    final looping = ReduceMotion.loopingOf(context);
    if (looping && !_breath.isAnimating) {
      _breath.repeat(reverse: true);
    } else if (!looping && _breath.isAnimating) {
      _breath.stop();
      _breath.value = 0.45;
    } else if (!looping) {
      _breath.value = 0.45;
    }
  }

  void _playSheen() {
    if (ReduceMotion.of(context)) {
      _sheen.value = 1;
      return;
    }
    _sheen.forward(from: 0);
  }

  @override
  void dispose() {
    _breath.dispose();
    _sheen.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: Listenable.merge([_breath, _sheen, _burst]),
      builder: (context, child) {
        final glow = 0.35 + (_breath.value * 0.65);
        final burst = Curves.easeOut.transform(_burst.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.10 + glow * 0.16),
                blurRadius: 18 + glow * 16,
                spreadRadius: glow * 1.2,
              ),
              BoxShadow(
                color: scheme.secondary.withValues(alpha: 0.06 + glow * 0.10),
                blurRadius: 28 + glow * 10,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Stack(
              children: [
                child!,
                if (_sheen.value > 0 && _sheen.value < 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SheenPainter(
                          progress: _sheen.value,
                          color: Colors.white.withValues(alpha: 0.34),
                        ),
                      ),
                    ),
                  ),
                if (burst > 0 && burst < 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _FavoriteBurstPainter(
                          progress: burst,
                          color: const Color(0xFFE85D75),
                          accent: scheme.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _SheenPainter extends CustomPainter {
  const _SheenPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final dx = ui.lerpDouble(-size.width, size.width * 1.2, progress)!;
    final rect = Rect.fromLTWH(
        dx, -size.height * 0.2, size.width * 0.42, size.height * 1.4);
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.topRight,
        [
          color.withValues(alpha: 0),
          color,
          color.withValues(alpha: 0),
        ],
        const [0, 0.5, 1],
      );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.45);
    canvas.translate(-size.width / 2, -size.height / 2);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SheenPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _FavoriteBurstPainter extends CustomPainter {
  const _FavoriteBurstPainter({
    required this.progress,
    required this.color,
    required this.accent,
  });

  final double progress;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.28, size.height * 0.82);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 8; i++) {
      final angle = (i / 8) * math.pi * 2;
      final distance = 10 + progress * 28;
      final point =
          origin + Offset(math.cos(angle), math.sin(angle)) * distance;
      paint.color =
          (i.isEven ? color : accent).withValues(alpha: (1 - progress) * 0.85);
      canvas.drawCircle(point, 2.2 * (1 - progress * 0.4), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FavoriteBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
