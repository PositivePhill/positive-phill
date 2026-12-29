import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/sanctuary_soundscape.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/keep_awake.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/ambient_sparkle_field.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';
import 'package:positive_phill/widgets/sanctuary_sounds_sheet.dart';

/// A black full-screen hold for today's line, with optional calm music.
class StayScreen extends StatefulWidget {
  const StayScreen({super.key});

  @override
  State<StayScreen> createState() => _StayScreenState();
}

class _StayScreenState extends State<StayScreen> {
  final GlanceService _glance = GlanceService();
  SanctuaryAudioProvider? _sanctuary;
  String? _line;
  bool _startedMusicHere = false;

  @override
  void initState() {
    super.initState();
    unawaited(setKeepAwake(true));
    unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<SanctuaryAudioProvider>().startOnLaunch());
    });
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sanctuary = context.read<SanctuaryAudioProvider>();
  }

  Future<void> _load() async {
    final line = await _glance.publish();
    if (!mounted) return;
    setState(() => _line = line);
  }

  Future<void> _leave() async {
    final sanctuary = _sanctuary ?? context.read<SanctuaryAudioProvider>();
    if (_startedMusicHere && sanctuary.isPlaying) {
      await sanctuary.stop();
      _startedMusicHere = false;
    }
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _speak() async {
    final line = _line;
    if (line == null) return;
    HapticsService.feedback(FeedbackType.selection);
    final tts = context.read<TtsProvider>();
    if (tts.isSpeaking && tts.currentText == line) {
      await tts.stop();
      return;
    }
    await tts.speak(line);
  }

  Future<void> _toggleMusic() async {
    HapticsService.feedback(FeedbackType.selection);
    final sanctuary = context.read<SanctuaryAudioProvider>();
    if (sanctuary.isPlaying) {
      await sanctuary.stop();
      _startedMusicHere = false;
      return;
    }
    if (sanctuary.customSelected) {
      await sanctuary.playCustom();
    } else {
      await sanctuary.play(
        sanctuary.selectedSoundscape ?? SanctuarySoundscape.calmMusic,
      );
    }
    _startedMusicHere = true;
  }

  @override
  void dispose() {
    if (_startedMusicHere) {
      unawaited(_sanctuary?.stop());
    }
    unawaited(setKeepAwake(false));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sanctuary = context.watch<SanctuaryAudioProvider>();
    final musicOn = sanctuary.isPlaying;
    const cream = Color(0xFFFFF8F1);
    const muted = Color(0xFFB7B1C7);
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            const Positioned.fill(
              child: AmbientSparkleField(night: true, density: 16),
            ),
            SafeArea(
              child: Padding(
                padding: AppSpacing.paddingLg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Leave Stay',
                        onPressed: _leave,
                        icon: const Icon(Icons.close_rounded, color: cream),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'POSITIVE PHILL',
                      textAlign: TextAlign.center,
                      style: textTheme.labelMedium?.copyWith(
                        color: muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.4,
                        shadows: const [
                          Shadow(
                            color: Color(0x668FE6D6),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AnimatedOpacity(
                      opacity: _line == null ? 0.55 : 1,
                      duration: ReduceMotion.of(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 520),
                      child: Text(
                        _line ?? 'Loading today\'s line…',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(
                          color: cream,
                          fontSize: 32,
                          height: 1.28,
                          fontWeight: FontWeight.w600,
                          shadows: const [
                            Shadow(
                              color: Color(0x998FE6D6),
                              blurRadius: 22,
                            ),
                            Shadow(
                              color: Color(0x66D4CBFF),
                              blurRadius: 36,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Speak',
                          onPressed: _line == null ? null : _speak,
                          icon: const Icon(Icons.volume_up_rounded),
                          color: const Color(0xFF8FE6D6),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        IconButton(
                          tooltip: musicOn ? 'Stop music' : 'Play calm music',
                          onPressed: _toggleMusic,
                          icon: Icon(
                            musicOn
                                ? Icons.music_off_rounded
                                : Icons.music_note_rounded,
                          ),
                          color: const Color(0xFF8FE6D6),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      musicOn
                          ? sanctuary.settingsSubtitle()
                          : sanctuary.customSelected
                              ? 'Play your music'
                              : 'Play ${sanctuary.selectedSoundscape?.label.toLowerCase() ?? 'calm music'}',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: muted,
                        fontSize: 14,
                      ),
                    ),
                    TextButton(
                      onPressed: () => showSanctuarySoundsSheet(context),
                      child: Text(
                        'Switch songs or upload yours',
                        style: textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF8FE6D6),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'The screen stays on while you stay.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: muted.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
