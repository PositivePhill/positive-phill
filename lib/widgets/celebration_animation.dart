import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

class CelebrationAnimation extends StatefulWidget {
  final Widget child;
  final bool trigger;

  const CelebrationAnimation({
    super.key,
    required this.child,
    required this.trigger,
  });

  @override
  State<CelebrationAnimation> createState() => _CelebrationAnimationState();
}

class _CelebrationAnimationState extends State<CelebrationAnimation> {
  late ConfettiController _confettiController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = ReduceMotion.of(context);
    if (_reduceMotion) _confettiController.stop();
  }

  @override
  void didUpdateWidget(CelebrationAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger && !_reduceMotion) {
      _confettiController.play();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            particleDrag: 0.05,
            emissionFrequency: 0.05,
            numberOfParticles: 30,
            gravity: 0.3,
            shouldLoop: false,
            colors: const [
              Color(0xFF6F5CFF),
              Color(0xFF1FB8AE),
              Color(0xFFFF9F6B),
              Color(0xFFD4CBFF),
              Color(0xFFFFF8F1),
            ],
          ),
        ),
      ],
    );
  }
}
