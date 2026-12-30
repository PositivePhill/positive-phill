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
import 'package:positive_phill/services/stay_line_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/ambient_sparkle_field.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';
import 'package:positive_phill/widgets/sanctuary_sounds_sheet.dart';

/// A black full-screen hold for a chosen line, with optional calm music.
class StayScreen extends StatefulWidget {
  const StayScreen({super.key, this.initialLine});

  final String? initialLine;

  @override
  State<StayScreen> createState() => _StayScreenState();
}

class _StayScreenState extends State<StayScreen> {
  final GlanceService _glance = GlanceService();
  final StayLineService _stayLines = StayLineService();
  SanctuaryAudioProvider? _sanctuary;
  String? _line;
  List<StayLineChoice> _choices = const [];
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
    unawaited(_glance.publish());
    final line = await _stayLines.resolve(preferred: widget.initialLine);
    final choices = await _stayLines.choices(current: line);
    if (!mounted) return;
    setState(() {
      _line = line;
      _choices = choices;
    });
  }

  Future<void> _choose(String line) async {
    final text = line.trim();
    if (text.isEmpty || text == _line) return;
    HapticsService.feedback(FeedbackType.selection);
    await _stayLines.remember(text);
    final choices = await _stayLines.choices(current: text);
    if (!mounted) return;
    final tts = context.read<TtsProvider>();
    if (tts.isSpeaking) {
      await tts.stop();
    }
    setState(() {
      _line = text;
      _choices = choices;
    });
  }

  Future<void> _step(int delta) async {
    if (_choices.isEmpty || _line == null) return;
    final index = _choices.indexWhere((choice) => choice.text == _line);
    final current = index < 0 ? 0 : index;
    final next = (current + delta) % _choices.length;
    final wrapped = next < 0 ? next + _choices.length : next;
    await _choose(_choices[wrapped].text);
  }

  Future<void> _openPicker() async {
    if (_choices.isEmpty) return;
    HapticsService.feedback(FeedbackType.selection);
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF121212),
      sheetAnimationStyle: ReduceMotion.animationStyleOf(context),
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return _StayLineSheet(
          choices: _choices,
          selected: _line,
        );
      },
    );
    if (selected != null) {
      await _choose(selected);
    }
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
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
                                  icon: const Icon(Icons.close_rounded,
                                      color: cream),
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
                              GestureDetector(
                                onHorizontalDragEnd: (details) {
                                  final velocity = details.primaryVelocity ?? 0;
                                  if (velocity <= -180) {
                                    unawaited(_step(1));
                                  } else if (velocity >= 180) {
                                    unawaited(_step(-1));
                                  }
                                },
                                child: AnimatedOpacity(
                                  opacity: _line == null ? 0.55 : 1,
                                  duration: ReduceMotion.of(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 520),
                                  child: Text(
                                    _line ?? 'Loading a line…',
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
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    tooltip: 'Previous line',
                                    onPressed: _choices.length < 2
                                        ? null
                                        : () => unawaited(_step(-1)),
                                    icon:
                                        const Icon(Icons.chevron_left_rounded),
                                    color: const Color(0xFF8FE6D6),
                                  ),
                                  IconButton(
                                    tooltip: 'Speak',
                                    onPressed: _line == null ? null : _speak,
                                    icon: const Icon(Icons.volume_up_rounded),
                                    color: const Color(0xFF8FE6D6),
                                  ),
                                  IconButton(
                                    tooltip: musicOn
                                        ? 'Stop music'
                                        : 'Play calm music',
                                    onPressed: _toggleMusic,
                                    icon: Icon(
                                      musicOn
                                          ? Icons.music_off_rounded
                                          : Icons.music_note_rounded,
                                    ),
                                    color: const Color(0xFF8FE6D6),
                                  ),
                                  IconButton(
                                    tooltip: 'Next line',
                                    onPressed: _choices.length < 2
                                        ? null
                                        : () => unawaited(_step(1)),
                                    icon:
                                        const Icon(Icons.chevron_right_rounded),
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
                                onPressed: () =>
                                    showSanctuarySoundsSheet(context),
                                child: Text(
                                  'Switch songs or upload yours',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFF8FE6D6),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed:
                                    _choices.isEmpty ? null : _openPicker,
                                child: Text(
                                  'Choose a line',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFF8FE6D6),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'Swipe the line, or choose one. The screen stays on while you stay.',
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
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StayLineSheet extends StatelessWidget {
  const _StayLineSheet({
    required this.choices,
    required this.selected,
  });

  final List<StayLineChoice> choices;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFFFF8F1);
    const muted = Color(0xFFB7B1C7);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(20, 0, 20, bottomInset > 0 ? bottomInset : 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choose a line',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: cream,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.55,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: choices.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final choice = choices[index];
                final isSelected = choice.text == selected;
                return Material(
                  color: isSelected
                      ? const Color(0x338FE6D6)
                      : const Color(0xFF1C1C1C),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => Navigator.of(context).pop(choice.text),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            choice.source,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: const Color(0xFF8FE6D6),
                                  letterSpacing: 0.4,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            choice.text,
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: cream,
                                      height: 1.3,
                                    ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Staying with this line',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
