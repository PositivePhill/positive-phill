import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/models/daily_quests.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/quest_helper.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/ads_service.dart';
import 'package:positive_phill/services/deck_auto_play.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/notifications_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/affirmation_card.dart';
import 'package:positive_phill/widgets/ambient_sparkle_field.dart';
import 'package:positive_phill/widgets/board_room_background.dart';
import 'package:positive_phill/widgets/breath_pause.dart';
import 'package:positive_phill/widgets/celebration_animation.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

class SessionFlowScreen extends StatefulWidget {
  const SessionFlowScreen({super.key});

  @override
  State<SessionFlowScreen> createState() => _SessionFlowScreenState();
}

class _SessionFlowScreenState extends State<SessionFlowScreen> {
  final AffirmationsService _affirmationsService = AffirmationsService();
  final AdsService _adsService = AdsService();
  /* unused catergory we might use later or delete if not needed */
  /* List<AffirmationCategory> _selectedCategories = []; */
  List<Affirmation> _sessionPack = [];
  int _currentIndex = 0;
  bool _awaitingBreath = false;
  bool _sessionStarted = false;
  bool _sessionCompleted = false;
  bool _showCelebration = false;
  bool _autoPlayActive = false;
  bool _autoPlayPaused = false;
  int _autoPlayGen = 0;
  TtsProvider? _tts;

  @override
  void initState() {
    super.initState();
    _adsService.initialize();
    _adsService.loadInterstitialAd();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tts = context.read<TtsProvider>();
      _tts!.addListener(_onTtsChanged);
    });
  }

  @override
  void dispose() {
    _tts?.removeListener(_onTtsChanged);
    _stopAutoPlay();
    _adsService.dispose();
    super.dispose();
  }

  void _onTtsChanged() {
    if (!mounted) return;
    final tts = _tts;
    if (tts == null) return;
    if (!tts.autoPlay) {
      _autoPlayPaused = false;
      if (_autoPlayActive) _stopAutoPlay();
      if (mounted) setState(() {});
      return;
    }
    if (!_autoPlayPaused) _maybeStartAutoPlay();
  }

  void _maybeStartAutoPlay() {
    if (!mounted || _autoPlayActive || _autoPlayPaused) return;
    if (!_sessionStarted || _sessionCompleted || _awaitingBreath) return;
    if (_sessionPack.isEmpty) return;
    _tts ??= context.read<TtsProvider>();
    final tts = _tts!;
    if (!tts.autoPlay) return;
    _autoPlayActive = true;
    final gen = ++_autoPlayGen;
    unawaited(_runAutoPlay(gen));
    setState(() {});
  }

  void _pauseAutoPlay({bool stopSpeech = true}) {
    final tts = context.read<TtsProvider>();
    if (!tts.autoPlay && !_autoPlayActive) return;
    _autoPlayPaused = true;
    _autoPlayActive = false;
    _autoPlayGen++;
    if (stopSpeech) unawaited(tts.stop());
    if (mounted) setState(() {});
  }

  void _resumeAutoPlay() {
    _autoPlayPaused = false;
    _maybeStartAutoPlay();
  }

  void _stopAutoPlay({bool stopSpeech = false}) {
    _autoPlayActive = false;
    _autoPlayGen++;
    if (stopSpeech) {
      final tts = _tts;
      if (tts != null) unawaited(tts.stop());
    }
  }

  Future<void> _runAutoPlay(int gen) async {
    while (mounted && gen == _autoPlayGen && _autoPlayActive) {
      if (!_sessionStarted || _sessionCompleted || _sessionPack.isEmpty) {
        break;
      }
      final tts = _tts;
      if (tts == null || !tts.autoPlay) break;
      if (_currentIndex < 0 || _currentIndex >= _sessionPack.length) break;
      final text = _sessionPack[_currentIndex].text;
      if (_currentIndex + 1 < _sessionPack.length) {
        unawaited(tts.prefetch(_sessionPack[_currentIndex + 1].text));
      } else if (tts.loopDeck) {
        unawaited(tts.prefetch(_sessionPack.first.text));
      }
      if (tts.voiceEnabled) {
        await tts.speakAndWait(text);
      } else {
        await Future<void>.delayed(DeckAutoPlay.silentDwell(text));
      }
      if (!mounted || gen != _autoPlayGen || !_autoPlayActive) return;
      await Future<void>.delayed(DeckAutoPlay.pauseAfterSpeech);
      if (!mounted || gen != _autoPlayGen || !_autoPlayActive) return;
      final next = DeckAutoPlay.nextIndex(
        current: _currentIndex,
        length: _sessionPack.length,
        loop: tts.loopDeck,
      );
      if (next == null) {
        _autoPlayActive = false;
        _autoPlayPaused = true;
        if (mounted) setState(() {});
        return;
      }
      setState(() => _currentIndex = next);
    }
  }

  void _onManualSpeakWillStart() {
    if (_autoPlayActive) _stopAutoPlay(stopSpeech: true);
  }

  void _onManualSpeakStopped() {
    final tts = context.read<TtsProvider>();
    if (!tts.autoPlay) return;
    _pauseAutoPlay(stopSpeech: false);
  }

  void _onManualSpeakFinished() {
    if (!mounted) return;
    final tts = context.read<TtsProvider>();
    if (!tts.autoPlay) return;
    unawaited(_continueAutoPlayAfterSpeak());
  }

  /// After a manual Speak, keep the session moving, including Loop.
  Future<void> _continueAutoPlayAfterSpeak() async {
    if (!mounted || _sessionPack.isEmpty) return;
    final tts = _tts ?? context.read<TtsProvider>();
    if (!tts.autoPlay) return;
    final gen = ++_autoPlayGen;
    _autoPlayPaused = false;
    _autoPlayActive = true;
    if (mounted) setState(() {});
    await Future<void>.delayed(DeckAutoPlay.pauseAfterSpeech);
    if (!mounted || gen != _autoPlayGen || !_autoPlayActive) return;
    final next = DeckAutoPlay.nextIndex(
      current: _currentIndex,
      length: _sessionPack.length,
      loop: tts.loopDeck,
    );
    if (next == null) {
      _autoPlayActive = false;
      _autoPlayPaused = true;
      if (mounted) setState(() {});
      return;
    }
    setState(() {
      _autoPlayActive = false;
      _currentIndex = next;
    });
    _maybeStartAutoPlay();
  }

  Future<void> _startSessionWithCategories(
      List<AffirmationCategory> categories) async {
    final pack =
        await _affirmationsService.getSessionPackForCategories(categories);
    if (!mounted) return;
    setState(() {
      _sessionPack = pack;
      _awaitingBreath = true;
      _sessionStarted = false;
      _currentIndex = 0;
    });
  }

  void _onNext() {
    HapticsService.feedback(FeedbackType.selection);
    _pauseAutoPlay();

    if (_currentIndex < _sessionPack.length - 1) {
      setState(() => _currentIndex++);
    } else {
      _completeSession();
    }
  }

  Future<void> _completeSession() async {
    final userProvider = context.read<UserProvider>();
    await userProvider.completeSession();
    // Quest: complete today's session (centralised helper)
    if (mounted) await completeQuest(context, QuestType.completeSession);

    _stopAutoPlay(stopSpeech: true);
    setState(() {
      _sessionCompleted = true;
      _showCelebration = false;
    });

    if (_adsService.isInterstitialAdReady) {
      await Future.delayed(const Duration(seconds: 2));
      await _adsService.showInterstitialAd();
    }
  }

  @override
  Widget build(BuildContext context) {
    return CelebrationAnimation(
      trigger: _showCelebration,
      child: BoardRoomBackground(
        builder: (context, busyBackdrop) {
          final foreground = boardRoomForeground(context, busyBackdrop);
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: Text('Daily Session', style: TextStyle(color: foreground)),
              leading: IconButton(
                icon: Icon(Icons.close, color: foreground),
                onPressed: () {
                  _stopAutoPlay(stopSpeech: true);
                  context.pop();
                },
              ),
            ),
            body: Stack(
              children: [
                const Positioned.fill(child: AmbientSparkleField(density: 10)),
                SafeArea(
                  child: _awaitingBreath
                      ? BreathPause(
                          busyBackdrop: busyBackdrop,
                          onContinue: () {
                            if (!mounted) return;
                            setState(() {
                              _awaitingBreath = false;
                              _sessionStarted = true;
                            });
                            _maybeStartAutoPlay();
                          },
                        )
                      : !_sessionStarted
                          ? CategorySelection(
                              onConfirm: _startSessionWithCategories,
                              busyBackdrop: busyBackdrop,
                            )
                          : _sessionCompleted
                              ? LayoutBuilder(
                                  builder: (context, constraints) {
                                    return Center(
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: appContentLane(
                                              constraints.maxWidth),
                                        ),
                                        child: CompletionScreen(
                                          onDone: () => context.pop(),
                                          busyBackdrop: busyBackdrop,
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : LayoutBuilder(
                                  builder: (context, constraints) {
                                    return Center(
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: appContentLane(
                                              constraints.maxWidth),
                                        ),
                                        child: SessionContent(
                                          affirmation:
                                              _sessionPack[_currentIndex],
                                          currentIndex: _currentIndex,
                                          totalCount: _sessionPack.length,
                                          onNext: _onNext,
                                          busyBackdrop: busyBackdrop,
                                          autoPlayEnabled:
                                              context.select<TtsProvider, bool>(
                                                  (t) => t.autoPlay),
                                          autoPlayActive: _autoPlayActive,
                                          onToggleAutoPlay: () {
                                            if (_autoPlayActive) {
                                              _pauseAutoPlay();
                                            } else {
                                              _resumeAutoPlay();
                                            }
                                          },
                                          onSpeakWillStart:
                                              _onManualSpeakWillStart,
                                          onSpeakStopped: _onManualSpeakStopped,
                                          onSpeakFinished:
                                              _onManualSpeakFinished,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class CategorySelection extends StatefulWidget {
  final Future<void> Function(List<AffirmationCategory>) onConfirm;
  final bool busyBackdrop;

  const CategorySelection({
    super.key,
    required this.onConfirm,
    this.busyBackdrop = false,
  });

  @override
  State<CategorySelection> createState() => _CategorySelectionState();
}

class _CategorySelectionState extends State<CategorySelection> {
  final Set<AffirmationCategory> _selected = {};

  void _toggle(AffirmationCategory c) {
    setState(() {
      if (_selected.contains(c)) {
        _selected.remove(c);
      } else {
        _selected.add(c);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final foreground = boardRoomForeground(context, widget.busyBackdrop);
    final muted = widget.busyBackdrop
        ? Colors.white.withValues(alpha: 0.82)
        : colorScheme.onSurfaceVariant;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose your focus',
                style: textTheme.headlineMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Pick one or more themes. This takes a couple of quiet minutes.',
                style: textTheme.bodyMedium?.copyWith(
                  color: muted,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 280,
                    mainAxisExtent: 110,
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                  ),
                  itemCount: AffirmationCategory.values.length,
                  itemBuilder: (context, index) {
                    final category = AffirmationCategory.values[index];
                    final isSelected = _selected.contains(category);
                    return CategoryCard(
                      category: category,
                      isSelected: isSelected,
                      onTap: () => _toggle(category),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _selected.isEmpty
                      ? null
                      : () async {
                          await widget.onConfirm(_selected.toList());
                        },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start Session'),
                  style: FilledButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    backgroundColor: widget.busyBackdrop
                        ? Colors.white
                        : colorScheme.primary,
                    foregroundColor: widget.busyBackdrop
                        ? const Color(0xFF1A1730)
                        : colorScheme.onPrimary,
                    disabledBackgroundColor: widget.busyBackdrop
                        ? Colors.white.withValues(alpha: 0.42)
                        : colorScheme.onSurface.withValues(alpha: 0.12),
                    disabledForegroundColor: widget.busyBackdrop
                        ? const Color(0xFF1A1730).withValues(alpha: 0.72)
                        : colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryCard extends StatelessWidget {
  final AffirmationCategory category;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryCard({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final borderColor = isSelected
        ? colorScheme.primary
        : colorScheme.outline.withValues(alpha: 0.18);
    final bg = isSelected ? colorScheme.primaryContainer : colorScheme.surface;
    final textColor =
        isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AnimatedContainer(
        duration: ReduceMotion.of(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      category.displayName,
                      style: textTheme.titleMedium?.copyWith(
                          color: textColor, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Positioned(
                top: 4,
                right: 4,
                child: Icon(Icons.check_circle,
                    color: colorScheme.primary, size: 18),
              ),
          ],
        ),
      ),
    );
  }
}

class SessionContent extends StatelessWidget {
  final Affirmation affirmation;
  final int currentIndex;
  final int totalCount;
  final VoidCallback onNext;
  final bool busyBackdrop;
  final bool autoPlayEnabled;
  final bool autoPlayActive;
  final VoidCallback onToggleAutoPlay;
  final VoidCallback onSpeakWillStart;
  final VoidCallback onSpeakStopped;
  final VoidCallback onSpeakFinished;

  const SessionContent({
    super.key,
    required this.affirmation,
    required this.currentIndex,
    required this.totalCount,
    required this.onNext,
    this.busyBackdrop = false,
    this.autoPlayEnabled = false,
    this.autoPlayActive = false,
    required this.onToggleAutoPlay,
    required this.onSpeakWillStart,
    required this.onSpeakStopped,
    required this.onSpeakFinished,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final muted = busyBackdrop
        ? Colors.white.withValues(alpha: 0.86)
        : colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: (currentIndex + 1) / totalCount,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.secondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Card ${currentIndex + 1} of $totalCount',
            style: textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const Spacer(),
          AnimatedSwitcher(
            duration: ReduceMotion.of(context)
                ? Duration.zero
                : const Duration(milliseconds: 280),
            child: AffirmationCard(
              key: ValueKey(affirmation.id),
              affirmation: affirmation,
              showActions: true,
              shareSubtitle: affirmation.categories.isNotEmpty
                  ? affirmation.categories.first.displayName
                  : null,
              onSpeakWillStart: onSpeakWillStart,
              onSpeakStopped: onSpeakStopped,
              onSpeakFinished: onSpeakFinished,
            ),
          ),
          if (autoPlayEnabled) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: onToggleAutoPlay,
              icon: Icon(
                autoPlayActive ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: busyBackdrop ? Colors.white : colorScheme.primary,
              ),
              label: Text(
                autoPlayActive ? 'Pause Auto-Play' : 'Resume Auto-Play',
                style: TextStyle(
                  color: busyBackdrop ? Colors.white : colorScheme.primary,
                ),
              ),
            ),
          ],
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onNext,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                backgroundColor: colorScheme.primary,
              ),
              child: Text(
                currentIndex < totalCount - 1 ? 'Next' : 'Complete',
                style: TextStyle(
                  fontSize: 18,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CompletionScreen extends StatelessWidget {
  final VoidCallback onDone;
  final bool busyBackdrop;

  const CompletionScreen({
    super.key,
    required this.onDone,
    this.busyBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final userProvider = context.watch<UserProvider>();
    final foreground = boardRoomForeground(context, busyBackdrop);
    final muted = busyBackdrop
        ? Colors.white.withValues(alpha: 0.82)
        : colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Session complete',
            style: textTheme.headlineMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'You showed up for yourself today.',
            style: textTheme.titleMedium?.copyWith(color: muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colorScheme.surface.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              children: [
                Text(
                  '+20 XP',
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${userProvider.progress.streak} day streak',
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (!kIsWeb) const _SessionReminderOffer(),
          if (!kIsWeb) const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onDone,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                backgroundColor: colorScheme.primary,
              ),
              child: Text('Done',
                  style: TextStyle(fontSize: 18, color: colorScheme.onPrimary)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionReminderOffer extends StatefulWidget {
  const _SessionReminderOffer();

  @override
  State<_SessionReminderOffer> createState() => _SessionReminderOfferState();
}

class _SessionReminderOfferState extends State<_SessionReminderOffer> {
  bool _visible = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await StorageService().getNotificationsEnabled();
    if (mounted) setState(() => _visible = !enabled);
  }

  Future<void> _enable() async {
    final storage = StorageService();
    final hour = await storage.getReminderHour();
    final minute = await storage.getReminderMinute();
    await NotificationsService.instance.init();
    await storage.setNotificationsEnabled(true);
    await NotificationsService.instance.scheduleDailyAffirmation(
      time: TimeOfDay(hour: hour, minute: minute),
    );
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    if (_done) {
      return Text(
        'A quiet reminder is set for tomorrow.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return TextButton(
      onPressed: _enable,
      child: const Text('Remind me tomorrow'),
    );
  }
}
