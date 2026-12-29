import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/home_panel.dart';

/// Home entry to Rescue mode. Hidden when Focus/Zen mode is on (caller responsibility).
class SosEntryCard extends StatelessWidget {
  final List<Shadow>? textShadows;

  const SosEntryCard({
    super.key,
    this.textShadows,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // The card surface is opaque; dark shadows only help light text.
    final headingShadows =
        colorScheme.onSurface.computeLuminance() > 0.5 ? textShadows : null;

    return ValueListenableBuilder<double>(
      valueListenable: StorageService.panelOpacity,
      builder: (context, _, __) {
        return Material(
          color: glassFill(context),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () {
              HapticsService.feedback(FeedbackType.selection);
              context.push(AppRoutes.rescue);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.spa_outlined,
                    color: colorScheme.onSurface,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need a quieter minute?',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                            shadows: headingShadows,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Open a short reset',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
