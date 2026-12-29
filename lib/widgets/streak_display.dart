import 'package:flutter/material.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';

class StreakDisplay extends StatelessWidget {
  final int streak;
  final List<Shadow>? textShadows;

  /// Stronger frost + text when Home uses image/video scrim.
  final bool stressedBackdrop;

  const StreakDisplay({
    super.key,
    required this.streak,
    this.textShadows,
    this.stressedBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;

    final glass = StorageService.panelOpacity.value;
    final gradAlpha =
        (glass * (stressedBackdrop ? 0.9 : 0.7)).clamp(0.18, 0.85);
    final borderAlpha = stressedBackdrop ? 0.38 : 0.2;

    final subtitleColor = stressedBackdrop
        ? (isLight
            ? colorScheme.onSurface.withValues(alpha: 0.88)
            : colorScheme.onSurfaceVariant)
        : colorScheme.onSurfaceVariant;

    // On a plain backdrop the frosted box shows the surface beneath, so dark
    // text gains nothing from a dark backlight; keep it only for light text
    // or when a photo/video sits behind the box.
    final inheritedShadows =
        stressedBackdrop || colorScheme.onSurface.computeLuminance() > 0.5
            ? textShadows
            : null;

    final titleShadows = <Shadow>[
      ...?inheritedShadows,
      if (stressedBackdrop && isLight)
        Shadow(
          color: Colors.white.withValues(alpha: 0.72),
          blurRadius: 3,
          offset: Offset.zero,
        ),
    ];

    final subtitleShadows = <Shadow>[
      ...?inheritedShadows,
      if (stressedBackdrop && isLight)
        Shadow(
          color: Colors.white.withValues(alpha: 0.65),
          blurRadius: 3,
          offset: Offset.zero,
        ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.tertiary.withValues(alpha: gradAlpha),
            colorScheme.secondary.withValues(alpha: gradAlpha),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: colorScheme.outline.withValues(alpha: borderAlpha),
          width: 1,
        ),
        boxShadow: stressedBackdrop
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isLight ? 0.14 : 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          const Text(
            '🔥',
            style: TextStyle(fontSize: 32),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$streak Day Streak',
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  shadows: titleShadows.isEmpty ? null : titleShadows,
                ),
              ),
              Text(
                streak > 0 ? 'Keep it going!' : 'Start today!',
                style: textTheme.bodySmall?.copyWith(
                  color: subtitleColor,
                  fontWeight:
                      stressedBackdrop && isLight ? FontWeight.w600 : null,
                  shadows: subtitleShadows.isEmpty ? null : subtitleShadows,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
