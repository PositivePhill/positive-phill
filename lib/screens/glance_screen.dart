import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/ambient_sparkle_field.dart';
import 'package:positive_phill/widgets/board_room_background.dart';

/// A quiet full-screen card for today's line, meant to be opened at a glance.
class GlanceScreen extends StatefulWidget {
  const GlanceScreen({super.key});

  @override
  State<GlanceScreen> createState() => _GlanceScreenState();
}

class _GlanceScreenState extends State<GlanceScreen> {
  final GlanceService _glance = GlanceService();
  String? _line;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<SanctuaryAudioProvider>().startOnLaunch());
    });
    _load();
  }

  Future<void> _load() async {
    final line = await _glance.publish();
    if (!mounted) return;
    setState(() => _line = line);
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

  @override
  Widget build(BuildContext context) {
    return BoardRoomBackground(
      builder: (context, busyBackdrop) {
        final foreground =
            busyBackdrop ? Colors.white : const Color(0xFF1A1730);
        final muted = busyBackdrop
            ? Colors.white.withValues(alpha: 0.82)
            : const Color(0xFF5C5670);
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              const Positioned.fill(child: AmbientSparkleField(density: 10)),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: AppSpacing.paddingLg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              tooltip: 'Back',
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.home);
                                }
                              },
                              icon: Icon(Icons.arrow_back_rounded,
                                  color: foreground),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _glance.roomLabel,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              color: muted,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            "Today's glance",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.fraunces(
                              color: foreground,
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x336F5CFF),
                                  blurRadius: 28,
                                ),
                                BoxShadow(
                                  color: Color(0x228FE6D6),
                                  blurRadius: 36,
                                ),
                              ],
                            ),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(24, 28, 24, 20),
                              child: Column(
                                children: [
                                  Text(
                                    _line ?? 'Loading today\'s line…',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.fraunces(
                                      color: const Color(0xFF1A1730),
                                      fontSize: 26,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  IconButton(
                                    tooltip: 'Speak',
                                    onPressed: _line == null ? null : _speak,
                                    icon: const Icon(Icons.volume_up_rounded),
                                    color: const Color(0xFF6F5CFF),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () => context.go(AppRoutes.session),
                            child: const Text('Start Daily Session'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton(
                            onPressed: () => context.push(
                              AppRoutes.stay,
                              extra: _line,
                            ),
                            child: const Text("Stay with this line"),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: () => context.go(AppRoutes.home),
                            child: Text(
                              "Open today's cards",
                              style: TextStyle(color: foreground),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
