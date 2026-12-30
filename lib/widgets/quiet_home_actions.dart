import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/sanctuary_sounds_sheet.dart';

/// Compact Home tools. Reset, Stay, and Music stay one tap away without
/// covering the background with three stacked cards.
class QuietHomeActions extends StatelessWidget {
  const QuietHomeActions({
    super.key,
    this.stayLine,
    this.foreground,
    this.textShadows,
  });

  final String? stayLine;
  final Color? foreground;
  final List<Shadow>? textShadows;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ink = foreground ?? colorScheme.onSurface;
    final sanctuary = context.watch<SanctuaryAudioProvider>();
    final musicPlaying = sanctuary.isPlaying;

    return Row(
      children: [
        Expanded(
          child: _QuietAction(
            icon: Icons.spa_outlined,
            label: 'Reset',
            tooltip: 'Open a short reset',
            foreground: ink,
            textShadows: textShadows,
            onTap: () => context.push(AppRoutes.rescue),
          ),
        ),
        Expanded(
          child: _QuietAction(
            icon: Icons.nightlight_round,
            label: 'Stay',
            tooltip: 'Stay with a line',
            foreground: ink,
            textShadows: textShadows,
            onTap: () {
              final chosen = stayLine?.trim();
              context.push(
                AppRoutes.stay,
                extra: (chosen == null || chosen.isEmpty) ? null : chosen,
              );
            },
          ),
        ),
        Expanded(
          child: _QuietAction(
            icon: musicPlaying
                ? Icons.music_note_rounded
                : Icons.music_note_outlined,
            label: 'Music',
            tooltip: musicPlaying ? 'Music is playing' : 'Music',
            foreground: musicPlaying ? colorScheme.secondary : ink,
            textShadows: textShadows,
            onTap: () => showSanctuarySoundsSheet(context),
          ),
        ),
      ],
    );
  }
}

class _QuietAction extends StatelessWidget {
  const _QuietAction({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.foreground,
    required this.onTap,
    this.textShadows,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color foreground;
  final List<Shadow>? textShadows;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () {
            HapticsService.feedback(FeedbackType.selection);
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: foreground, size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w500,
                    shadows: textShadows,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
