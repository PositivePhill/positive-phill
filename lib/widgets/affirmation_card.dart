import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/models/card_look.dart';
import 'package:positive_phill/models/daily_quests.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/quest_helper.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/affirmation_glow.dart';
import 'package:positive_phill/widgets/affirmation_share_sheet.dart';
import 'package:positive_phill/widgets/glass_container.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

class AffirmationCard extends StatefulWidget {
  final Affirmation affirmation;
  final bool showActions;
  final bool textBacklightEnabled;

  /// Home uses a frosted panel. Other screens keep the solid card.
  final bool glass;

  /// Optional label on share card (e.g. category name).
  final String? shareSubtitle;

  /// Called before a manual Speak starts, so Auto-Play can yield the voice.
  final VoidCallback? onSpeakWillStart;

  /// Called when the user stops a manual Speak.
  final VoidCallback? onSpeakStopped;

  /// Called after a manual Speak finishes on its own.
  final VoidCallback? onSpeakFinished;

  const AffirmationCard({
    super.key,
    required this.affirmation,
    this.showActions = true,
    this.textBacklightEnabled = true,
    this.glass = false,
    this.shareSubtitle,
    this.onSpeakWillStart,
    this.onSpeakStopped,
    this.onSpeakFinished,
  });

  @override
  State<AffirmationCard> createState() => _AffirmationCardState();
}

class _AffirmationCardState extends State<AffirmationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  final ScrollController _textScrollController = ScrollController();
  int _speakGen = 0;
  int _favoriteBurst = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<TtsProvider>().prefetch(widget.affirmation.text));
    });
  }

  @override
  void didUpdateWidget(covariant AffirmationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.affirmation.text != widget.affirmation.text) {
      unawaited(context.read<TtsProvider>().prefetch(widget.affirmation.text));
    }
  }

  @override
  void dispose() {
    _textScrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  static const double _maxTextWidth = 600;

  /// Smallest unscaled font size used when shrinking to fit; the user's
  /// text scale still applies on top of it.
  static const double _minFontSize = 16;

  TextStyle _fittedTextStyle(
    BuildContext context,
    TextStyle base, {
    required double maxWidth,
    required double maxHeight,
  }) {
    final maxFontSize = base.fontSize ?? 24;
    if (!maxHeight.isFinite || maxFontSize <= _minFontSize) return base;

    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    for (var size = maxFontSize; size > _minFontSize; size -= 1) {
      final candidate = base.copyWith(fontSize: size);
      final painter = TextPainter(
        text: TextSpan(text: widget.affirmation.text, style: candidate),
        textAlign: TextAlign.center,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(maxWidth: maxWidth);
      final fits = painter.height <= maxHeight;
      painter.dispose();
      if (fits) return candidate;
    }
    return base.copyWith(fontSize: _minFontSize);
  }

  Future<void> _onFavorite() async {
    final userProvider = context.read<UserProvider>();
    final isFavorite = userProvider.isFavorite(widget.affirmation.id);
    if (!isFavorite) {
      if (!ReduceMotion.of(context)) {
        _controller.forward().then((_) => _controller.reverse());
        setState(() => _favoriteBurst++);
      }
      HapticsService.feedback(FeedbackType.light);
    }
    await userProvider.toggleFavorite(widget.affirmation.id);
    // Quest: favorite one affirmation (guarded inside completeQuest)
    if (!isFavorite && mounted) {
      await completeQuest(context, QuestType.favoriteOne);
    }
  }

  void _onShare() {
    HapticsService.feedback(FeedbackType.selection);
    showAffirmationShareSheet(
      context: context,
      affirmation: widget.affirmation,
      categoryLabel: widget.shareSubtitle,
    );
  }

  Future<void> _onSpeak() async {
    final tts = context.read<TtsProvider>();
    if (!tts.voiceEnabled) return;
    final isThisCardSpeaking =
        tts.isSpeaking && tts.currentText == widget.affirmation.text;
    if (isThisCardSpeaking) {
      _speakGen++;
      await tts.stop();
      widget.onSpeakStopped?.call();
    } else {
      final gen = ++_speakGen;
      widget.onSpeakWillStart?.call();
      await tts.speakAndWait(widget.affirmation.text);
      if (!mounted || gen != _speakGen) return;
      // Quest: listen with voice
      await completeQuest(context, QuestType.usedVoice);
      if (!mounted || gen != _speakGen) return;
      widget.onSpeakFinished?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<UserProvider, bool>(
      (p) => p.progress.favorites.contains(widget.affirmation.id),
    );
    final isThisCardSpeaking = context.select<TtsProvider, bool>(
      (p) => p.isSpeaking && p.currentText == widget.affirmation.text,
    );
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<CardTint>(
      valueListenable: StorageService.cardTint,
      builder: (context, tint, _) {
        return ValueListenableBuilder<CardTextSize>(
          valueListenable: StorageService.cardTextSize,
          builder: (context, textSize, _) {
            return ValueListenableBuilder<double>(
              valueListenable: StorageService.panelOpacity,
              builder: (context, opacity, _) {
                final fill = opacity.clamp(0.22, 1.0);
                final textColor = tint.ink(colorScheme);
                final labelColor = tint.labelInk(colorScheme);
                // A dark backlight only helps light text; on dark text it
                // renders as a smudge.
                final List<Shadow>? textShadows = widget.textBacklightEnabled &&
                        textColor.computeLuminance() > 0.5
                    ? [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          offset: const Offset(0, 1),
                          blurRadius: 3,
                        ),
                      ]
                    : null;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: AffirmationGlow(
                    line: widget.affirmation.text,
                    favoriteBurst: _favoriteBurst,
                    child: _cardShell(
                      glass: widget.glass,
                      fill: fill,
                      tint: tint,
                      colorScheme: colorScheme,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Wraps at the card's real width and steps the font size down
                            // (never below the floor) to fit the height; scrolls as a last
                            // resort so text is never clipped or truncated.
                            Flexible(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final width =
                                      constraints.maxWidth < _maxTextWidth
                                          ? constraints.maxWidth
                                          : _maxTextWidth;
                                  final style = _fittedTextStyle(
                                    context,
                                    (textTheme.headlineSmall ??
                                            const TextStyle())
                                        .copyWith(
                                      color: textColor,
                                      fontSize: textSize.maxFontSize,
                                      height: 1.45,
                                      shadows: textShadows,
                                    ),
                                    maxWidth: width,
                                    maxHeight: constraints.maxHeight,
                                  );
                                  final painter = TextPainter(
                                    text: TextSpan(
                                      text: widget.affirmation.text,
                                      style: style,
                                    ),
                                    textAlign: TextAlign.center,
                                    textDirection: Directionality.of(context),
                                    textScaler:
                                        MediaQuery.textScalerOf(context),
                                  )..layout(maxWidth: width);
                                  final overflows = painter.height >
                                      constraints.maxHeight + 0.5;
                                  painter.dispose();
                                  return Center(
                                    child: SizedBox(
                                      width: width,
                                      // The thumb paints only when the text actually
                                      // overflows, signalling that more text is below.
                                      child: Scrollbar(
                                        controller: _textScrollController,
                                        thumbVisibility: overflows,
                                        child: SingleChildScrollView(
                                          controller: _textScrollController,
                                          physics: overflows
                                              ? const ClampingScrollPhysics()
                                              : const NeverScrollableScrollPhysics(),
                                          child: Text(
                                            widget.affirmation.text,
                                            key: const ValueKey(
                                                'affirmation-card-text'),
                                            style: style,
                                            textAlign: TextAlign.center,
                                            softWrap: true,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (widget.showActions) ...[
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: ScaleTransition(
                                      scale: _scaleAnimation,
                                      child: _CardAction(
                                        tooltip: 'Favorite',
                                        label: 'Favorite',
                                        labelColor: labelColor,
                                        glass: widget.glass,
                                        onPressed: _onFavorite,
                                        icon: Icon(
                                          isFavorite
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: isFavorite
                                              ? Colors.red
                                              : colorScheme.primary,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _CardAction(
                                      tooltip: 'Share',
                                      label: 'Share',
                                      labelColor: labelColor,
                                      glass: widget.glass,
                                      onPressed: _onShare,
                                      icon: Icon(
                                        Icons.share_rounded,
                                        color: colorScheme.primary,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _CardAction(
                                      tooltip:
                                          isThisCardSpeaking ? 'Stop' : 'Speak',
                                      label: isThisCardSpeaking
                                          ? 'Stop'
                                          : 'Listen',
                                      labelColor: labelColor,
                                      glass: widget.glass,
                                      onPressed: _onSpeak,
                                      icon: Icon(
                                        isThisCardSpeaking
                                            ? Icons.stop_rounded
                                            : Icons.volume_up_rounded,
                                        color: isThisCardSpeaking
                                            ? colorScheme.tertiary
                                            : colorScheme.primary,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

Widget _cardShell({
  required bool glass,
  required double fill,
  required CardTint tint,
  required ColorScheme colorScheme,
  required Widget child,
}) {
  final gradient = tint.cardGradient(colorScheme, fill);
  if (glass) {
    return GlassContainer(
      borderRadius: 24,
      gradient: gradient,
      borderColor: Colors.white.withValues(alpha: 0.35),
      borderWidth: 1.2,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.18),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
      child: child,
    );
  }
  return Container(
    decoration: BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(
        color: colorScheme.primary.withValues(alpha: 0.14),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: colorScheme.primary.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.tooltip,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.labelColor,
    this.glass = false,
  });

  final String tooltip;
  final String label;
  final Widget icon;
  final VoidCallback onPressed;
  final Color? labelColor;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final iconSlot = glass
        ? GlassContainer(
            shape: BoxShape.circle,
            fill: Colors.white.withValues(alpha: 0.18),
            borderColor: Colors.white.withValues(alpha: 0.32),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(child: icon),
            ),
          )
        : SizedBox(height: 32, child: Center(child: icon));
    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconSlot,
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color:
                        labelColor ?? Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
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
