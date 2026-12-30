import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/glass_container.dart';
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
    final onBusyRoom = ink.computeLuminance() > 0.7;
    final pill = onBusyRoom
        ? Colors.white.withValues(alpha: 0.16)
        : colorScheme.surface.withValues(alpha: 0.72);
    final border = onBusyRoom
        ? Colors.white.withValues(alpha: 0.30)
        : colorScheme.outline.withValues(alpha: 0.28);

    return Row(
      children: [
        Expanded(
          child: _QuietAction(
            icon: Icons.spa_outlined,
            label: 'Reset',
            tooltip: 'Open a short reset',
            foreground: ink,
            textShadows: textShadows,
            pill: pill,
            border: border,
            onTap: () => context.push(AppRoutes.rescue),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuietAction(
            icon: Icons.nightlight_round,
            label: 'Stay',
            tooltip: 'Stay with a line',
            foreground: ink,
            textShadows: textShadows,
            pill: pill,
            border: border,
            onTap: () {
              final chosen = stayLine?.trim();
              context.push(
                AppRoutes.stay,
                extra: (chosen == null || chosen.isEmpty) ? null : chosen,
              );
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuietAction(
            icon: musicPlaying
                ? Icons.music_note_rounded
                : Icons.music_note_outlined,
            label: 'Music',
            tooltip: musicPlaying ? 'Music is playing' : 'Music',
            foreground: musicPlaying ? Colors.white : ink,
            textShadows: musicPlaying ? null : textShadows,
            pill: musicPlaying
                ? const Color(0xFF2DD4BF).withValues(alpha: 0.35)
                : pill,
            border: musicPlaying
                ? const Color(0xFF5EEAD4).withValues(alpha: 0.90)
                : border,
            glow: musicPlaying
                ? [
                    BoxShadow(
                      color: const Color(0xFF2DD4BF).withValues(alpha: 0.42),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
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
    required this.pill,
    required this.border,
    required this.onTap,
    this.textShadows,
    this.glow,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color foreground;
  final Color pill;
  final Color border;
  final List<Shadow>? textShadows;
  final List<BoxShadow>? glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GlassContainer(
          borderRadius: 999,
          fill: pill,
          borderColor: border,
          boxShadow: glow ??
              [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () {
                HapticsService.feedback(FeedbackType.selection);
                onTap();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: foreground, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w500,
                          shadows: textShadows,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
