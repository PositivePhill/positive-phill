import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/home_panel.dart';

/// Home entry to the black Stay screen.
class StayEntryCard extends StatelessWidget {
  final List<Shadow>? textShadows;
  final String? line;

  const StayEntryCard({
    super.key,
    this.textShadows,
    this.line,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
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
              final chosen = line?.trim();
              context.push(
                AppRoutes.stay,
                extra: (chosen == null || chosen.isEmpty) ? null : chosen,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.nightlight_round,
                    color: colorScheme.onSurface,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stay with a line',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                            shadows: headingShadows,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Black screen, calm music, your pick',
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
