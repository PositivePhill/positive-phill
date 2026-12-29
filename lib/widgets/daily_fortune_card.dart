import 'package:flutter/material.dart';
import 'package:positive_phill/services/fortune_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/home_panel.dart';

class DailyFortuneCard extends StatelessWidget {
  const DailyFortuneCard({super.key, @visibleForTesting this.fortune});

  /// Defaults to [FortuneService.getToday].
  final DailyFortune? fortune;

  @override
  Widget build(BuildContext context) {
    final fortune = this.fortune ?? FortuneService.getToday();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final onCard = colorScheme.onSurface;

    return ValueListenableBuilder<double>(
      valueListenable: StorageService.panelOpacity,
      builder: (context, _, __) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: glassFill(context),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Eyebrow row, centered
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      "Today's energy",
                      style: textTheme.labelSmall?.copyWith(
                        color: onCard.withValues(alpha: 0.75),
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              // Energy title
              Text(
                fortune.energy,
                style: textTheme.headlineSmall?.copyWith(
                  color: onCard,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              // Lucky focus, centered
              Text.rich(
                TextSpan(
                  style: textTheme.bodyMedium?.copyWith(
                    color: onCard.withValues(alpha: 0.85),
                  ),
                  children: [
                    const TextSpan(text: 'Lucky Focus: '),
                    TextSpan(
                      text: fortune.luckyFocus,
                      style: TextStyle(
                        color: onCard,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              // Italic message
              Text(
                fortune.message,
                style: textTheme.bodyMedium?.copyWith(
                  color: onCard,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}
