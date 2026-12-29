import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/home_panel.dart';
import 'package:positive_phill/widgets/sanctuary_sounds_sheet.dart';

/// Home entry to switch sanctuary songs or upload a personal track.
class MusicEntryCard extends StatelessWidget {
  final List<Shadow>? textShadows;

  const MusicEntryCard({
    super.key,
    this.textShadows,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final headingShadows =
        colorScheme.onSurface.computeLuminance() > 0.5 ? textShadows : null;
    final sanctuary = context.watch<SanctuaryAudioProvider>();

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
              showSanctuarySoundsSheet(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: sanctuary.isPlaying
                          ? [
                              BoxShadow(
                                color: colorScheme.secondary
                                    .withValues(alpha: 0.55),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      sanctuary.isPlaying
                          ? Icons.music_note_rounded
                          : Icons.music_off_rounded,
                      color: sanctuary.isPlaying
                          ? colorScheme.secondary
                          : colorScheme.onSurface,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Music',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                            shadows: headingShadows,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sanctuary.settingsSubtitle(),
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
