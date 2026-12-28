import 'dart:async';

import 'package:flutter/material.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/board_room_background.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

/// One quiet breath before the first session card.
class BreathPause extends StatefulWidget {
  const BreathPause({
    super.key,
    required this.onContinue,
    required this.busyBackdrop,
  });

  final VoidCallback onContinue;
  final bool busyBackdrop;

  @override
  State<BreathPause> createState() => _BreathPauseState();
}

class _BreathPauseState extends State<BreathPause>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath;
  Timer? _advance;
  bool _continued = false;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ReduceMotion.of(context)) {
        _breath.repeat(reverse: true);
      }
      _advance = Timer(const Duration(seconds: 4), _continue);
    });
  }

  void _continue() {
    if (_continued) return;
    _continued = true;
    _advance?.cancel();
    widget.onContinue();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = ReduceMotion.of(context);
    final foreground = boardRoomForeground(context, widget.busyBackdrop);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _breath,
              builder: (context, child) {
                final scale = reduceMotion ? 1.0 : 0.86 + (_breath.value * 0.22);
                return Transform.scale(scale: scale, child: child);
              },
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                  border: Border.all(
                    color: foreground.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'One breath',
              style: textTheme.headlineSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Breathe in, then let it go.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: foreground.withValues(alpha: 0.86),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextButton(
              onPressed: _continue,
              child: Text(
                'Continue',
                style: TextStyle(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
