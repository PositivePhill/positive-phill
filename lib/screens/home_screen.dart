import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/models/board_video_preset.dart';
import 'package:positive_phill/models/background_gradient_preset.dart';
import 'package:positive_phill/models/daily_quests.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/quest_helper.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/deck_auto_play.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/platform/background_image.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/services/ads_service.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/affirmation_card.dart';
import 'package:positive_phill/widgets/ambient_sparkle_field.dart';
import 'package:positive_phill/widgets/daily_fortune_card.dart';
import 'package:positive_phill/widgets/daily_quest_card.dart';
import 'package:positive_phill/widgets/level_up_toast.dart';
import 'package:positive_phill/widgets/mood_bar.dart';
import 'package:positive_phill/widgets/streak_display.dart';
import 'package:positive_phill/widgets/quiet_home_actions.dart';
import 'package:positive_phill/widgets/streak_heatmap.dart';
import 'package:positive_phill/widgets/xp_progress_bar.dart';
import 'package:positive_phill/widgets/board_video_background.dart';
import 'package:positive_phill/widgets/custom_loop_video.dart';
import 'package:positive_phill/widgets/board_video_poster.dart';
import 'package:positive_phill/widgets/glass_container.dart';
import 'package:positive_phill/widgets/home_panel.dart';
import 'package:positive_phill/widgets/home_welcome.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

/// Text shadows for Home labels on photo/video/scrimmed backdrops (and the
/// optional user text backlight).
@visibleForTesting
List<Shadow>? homeReadabilityTextShadows({
  required bool needsReadabilityScrim,
  required bool textBacklight,
  required Brightness brightness,
}) {
  if (!needsReadabilityScrim && !textBacklight) return null;
  if (needsReadabilityScrim) {
    if (brightness == Brightness.light) {
      return [
        Shadow(
          color: Colors.black.withValues(alpha: 0.58),
          offset: const Offset(0, 1),
          blurRadius: 6,
        ),
        Shadow(
          color: Colors.black.withValues(alpha: 0.22),
          offset: Offset.zero,
          blurRadius: 12,
        ),
      ];
    }
    return [
      Shadow(
        color: Colors.black.withValues(alpha: 0.72),
        offset: const Offset(0, 1),
        blurRadius: 3,
      ),
    ];
  }
  // Plain light surfaces carry dark text; a black backlight only smudges it.
  if (brightness == Brightness.light) return null;
  return [
    Shadow(
      color: Colors.black.withValues(alpha: 0.6),
      offset: const Offset(1, 1),
      blurRadius: 4,
    ),
  ];
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AffirmationsService _affirmationsService = AffirmationsService();
  final AdsService _adsService = AdsService();
  PageController _pageController = PageController();

  List<Affirmation> _currentPack = [];
  String _dailyTheme = '';
  AffirmationCategory? _selectedCategory;
  int _currentPage = 0;
  final ValueNotifier<int> _pageIndex = ValueNotifier<int>(0);

  String? get _stayLine {
    if (_currentPack.isEmpty) return null;
    final index = _currentPage.clamp(0, _currentPack.length - 1);
    return _currentPack[index].text;
  }

  bool _zenMode = false;
  bool _welcomeOpen = !StorageService.homeWelcomeSeen.value;
  bool _todayOpen = false;
  bool _readyForAutoRead = false;
  bool _snapListenerAttached = false;
  bool _autoPlayActive = false;
  bool _autoPlayPaused = false;
  bool _autoPlayAdvancing = false;
  bool _routeWasCurrent = true;
  int _autoPlayGen = 0;
  TtsProvider? _tts;

  /// Video is mounted only after Home has rendered once (poster shows first).
  final ValueNotifier<bool> _videoMountAllowed = ValueNotifier<bool>(false);
  bool _videoMountScheduled = false;

  /// Presets whose playback failed this session. Never persisted: the saved
  /// preference stays and the poster remains visible.
  final Set<BoardVideoPreset> _videoUnavailableThisSession = {};

  // Debounce timer for auto-read on PageView swipes. Coalesces fast swipes
  // and gives TtsProvider time to settle between page changes.
  Timer? _autoReadDebounce;

  // Mood state (local, persisted via StorageService)
  DailyMood? _selectedMood;

  ValueNotifier<int>? _levelUpNotifier;

  @override
  void initState() {
    super.initState();
    _adsService.initialize();
    _adsService.loadRewardedAd();
    _adsService.loadInterstitialAd();
    unawaited(_loadDailyContent());
    unawaited(_loadCustomBackground());
    unawaited(_loadZenMode());
    unawaited(_loadMood());
    unawaited(_loadBackgroundPreset());
    // Board video notifier is hydrated in main; re-read once post-frame so a
    // late prefs sync cannot leave Home stuck on none (no SharedPreferences reads in build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadBoardVideoPreset());
    });
    _listenForLevelUp();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tts = context.read<TtsProvider>();
      _tts!.addListener(_onTtsChanged);
      _maybeStartAutoPlay();
      unawaited(context.read<SanctuaryAudioProvider>().startOnLaunch());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (_routeWasCurrent && !current) {
      _stopAutoPlay(stopSpeech: true);
    } else if (!_routeWasCurrent && current && !_autoPlayPaused) {
      _maybeStartAutoPlay();
    }
    _routeWasCurrent = current;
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

  /// PageView is not in the tree until the daily pack loads, so the snap
  /// listener has to attach after that first layout.
  void _ensureSnapListener() {
    if (_snapListenerAttached || !_pageController.hasClients) return;
    _pageController.position.isScrollingNotifier.addListener(_onDeckScrollIdle);
    _snapListenerAttached = true;
  }

  void _onDeckScrollIdle() {
    if (!_pageController.hasClients) return;
    if (_pageController.position.isScrollingNotifier.value) return;
    _snapDeckIfIdle();
  }

  void _scheduleDeckSnap() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureSnapListener();
      _snapDeckIfIdle();
    });
  }

  void _snapDeckIfIdle() {
    if (!mounted || !_pageController.hasClients || _currentPack.isEmpty) {
      return;
    }
    if (_pageController.position.isScrollingNotifier.value) return;
    final page = _pageController.page;
    if (page == null) return;
    final target = page.round().clamp(0, _currentPack.length - 1);
    if ((page - target).abs() < 0.01) return;
    unawaited(_pageController.animateToPage(
      target,
      duration: ReduceMotion.of(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
    ));
  }

  // ── Level-up toast ───────────────────────────────────────────────────────

  void _listenForLevelUp() {
    // Listen after the first frame so UserProvider is loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final n = context.read<UserProvider>().levelUpNotifier;
      _levelUpNotifier = n;
      n.addListener(_onLevelUp);
    });
  }

  void _onLevelUp() {
    if (!mounted) return;
    final level = context.read<UserProvider>().levelUpNotifier.value;
    if (level > 0) {
      LevelUpToast.show(context, level);
    }
  }

  @override
  void dispose() {
    _tts?.removeListener(_onTtsChanged);
    _stopAutoPlay();
    _levelUpNotifier?.removeListener(_onLevelUp);
    _autoReadDebounce?.cancel();
    if (_snapListenerAttached && _pageController.hasClients) {
      _pageController.position.isScrollingNotifier
          .removeListener(_onDeckScrollIdle);
    }
    _pageController.dispose();
    _pageIndex.dispose();
    _adsService.dispose();
    _videoMountAllowed.dispose();
    super.dispose();
  }

  // ── Background ───────────────────────────────────────────────────────────

  Future<void> _loadCustomBackground() async {
    final storage = StorageService();
    final path = await storage.getCustomBackgroundPath();
    final web = await storage.getCustomBackgroundWeb();
    await storage.getCustomBackgroundAlignment();
    await storage.getTextBacklightEnabled();
    if (mounted) {
      StorageService.customBackgroundPath.value = path;
      StorageService.customBackgroundWeb.value = web;
    }
  }

  Future<void> _loadBackgroundPreset() async {
    await StorageService().getBackgroundGradientPreset();
  }

  Future<void> _loadBoardVideoPreset() async {
    final preset = await StorageService().getBoardVideoPreset();
    StorageService.boardVideoPreset.value = preset;
  }

  /// Slim header actions. Icons stay visible; they are not inside filled circles.
  Widget _homeHeaderIconButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
    required Color color,
    List<Shadow>? shadows,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      icon: Icon(icon, size: 22, shadows: shadows),
      color: color,
    );
  }

  // ── Zen mode ─────────────────────────────────────────────────────────────

  Future<void> _loadZenMode() async {
    final enabled = await StorageService().getZenModeEnabled();
    if (mounted) setState(() => _zenMode = enabled);
  }

  Future<void> _toggleZenMode() async {
    HapticsService.feedback(FeedbackType.selection);
    final next = !_zenMode;
    setState(() => _zenMode = next);
    await StorageService().setZenModeEnabled(next);
    // Quest: entering focus mode
    if (next && mounted) {
      await completeQuest(context, QuestType.enteredFocusMode);
    }
  }

  // ── Mood ─────────────────────────────────────────────────────────────────

  static String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadMood() async {
    final storage = StorageService();
    final savedDate = await storage.getDailyMoodDate();
    final savedMood = await storage.getDailyMoodValue();
    if (!mounted) return;
    if (savedDate == _todayString() && savedMood != null) {
      final mood = DailyMood.values.firstWhere(
        (m) => m.name == savedMood,
        orElse: () => DailyMood.hopeful,
      );
      setState(() => _selectedMood = mood);
    }
  }

  Future<void> _onMoodSelected(DailyMood mood) async {
    HapticsService.feedback(FeedbackType.selection);
    setState(() => _selectedMood = mood);
    await StorageService().setDailyMood(mood.name, _todayString());
    // Change affirmation pack to match mood's suggested category
    await _onCategoryChanged(mood.suggestedCategory);
    if (mounted) {
      ScaffoldMessenger.of(context).showMotionAwareSnackBar(
        SnackBar(
          content: Text(
              'Showing ${mood.suggestedCategory.displayName} affirmations for your mood'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // ── Affirmation content ───────────────────────────────────────────────────

  Future<void> _loadDailyContent() async {
    await AffirmationsService.preload();
    final pack =
        await _affirmationsService.getDailyPack(category: _selectedCategory);
    final line = await GlanceService().todaysLine();
    final savedPage = await StorageService().getDeckPage(_todayString());
    if (!mounted) return;
    final page = pack.isEmpty ? 0 : savedPage.clamp(0, pack.length - 1);
    _replaceDeckController(page);
    setState(() {
      _dailyTheme = line;
      _currentPack = pack;
      _currentPage = page;
      _pageIndex.value = page;
    });
    setState(() => _readyForAutoRead = true);
    _scheduleDeckSnap();
    _prefetchVisibleVoice();
    _speakCurrentIfAutoRead();
    _maybeStartAutoPlay();
    unawaited(GlanceService().publish());
  }

  /// PageView is built only after the pack arrives, so today's saved card
  /// has to be the controller's first page.
  void _replaceDeckController(int page) {
    if (_snapListenerAttached && _pageController.hasClients) {
      _pageController.position.isScrollingNotifier
          .removeListener(_onDeckScrollIdle);
    }
    _snapListenerAttached = false;
    final previous = _pageController;
    _pageController = PageController(initialPage: page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous.dispose();
    });
  }

  void _speakCurrentIfAutoRead() {
    if (_welcomeOpen) return;
    if (!_readyForAutoRead || _currentPack.isEmpty) return;
    if (_currentPage < 0 || _currentPage >= _currentPack.length) return;
    final tts = context.read<TtsProvider>();
    if (tts.autoPlay) return;
    if (!tts.autoRead || !tts.voiceEnabled) return;
    unawaited(tts.speak(_currentPack[_currentPage].text));
  }

  void _maybeStartAutoPlay() {
    if (!mounted || _autoPlayActive || _autoPlayPaused || _welcomeOpen) return;
    if (!_readyForAutoRead || _currentPack.isEmpty) return;
    _tts ??= context.read<TtsProvider>();
    final tts = _tts!;
    if (!tts.autoPlay) return;
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (!routeCurrent) return;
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
      final tts = _tts;
      if (tts == null || !tts.autoPlay || _currentPack.isEmpty) break;
      if (_currentPage < 0 || _currentPage >= _currentPack.length) break;
      final text = _currentPack[_currentPage].text;
      _prefetchVisibleVoice();
      if (tts.voiceEnabled) {
        await tts.speakAndWait(text);
      } else {
        await Future<void>.delayed(DeckAutoPlay.silentDwell(text));
      }
      if (!mounted || gen != _autoPlayGen || !_autoPlayActive) return;
      await Future<void>.delayed(DeckAutoPlay.pauseAfterSpeech);
      if (!mounted || gen != _autoPlayGen || !_autoPlayActive) return;
      final next = DeckAutoPlay.nextIndex(
        current: _currentPage,
        length: _currentPack.length,
        loop: tts.loopDeck,
      );
      if (next == null) {
        _autoPlayActive = false;
        _autoPlayPaused = true;
        if (mounted) setState(() {});
        return;
      }
      if (!_pageController.hasClients) return;
      _autoPlayAdvancing = true;
      try {
        if (!mounted) return;
        if (ReduceMotion.of(context)) {
          _pageController.jumpToPage(next);
        } else {
          await _pageController.animateToPage(
            next,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      } finally {
        _autoPlayAdvancing = false;
      }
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

  /// After a manual Speak, keep Auto-Play moving, including Loop.
  Future<void> _continueAutoPlayAfterSpeak() async {
    if (!mounted || _currentPack.isEmpty) return;
    final tts = _tts ?? context.read<TtsProvider>();
    if (!tts.autoPlay) return;
    final gen = ++_autoPlayGen;
    _autoPlayPaused = false;
    _autoPlayActive = true;
    if (mounted) setState(() {});
    await Future<void>.delayed(DeckAutoPlay.pauseAfterSpeech);
    if (!mounted || gen != _autoPlayGen || !_autoPlayActive) return;
    final next = DeckAutoPlay.nextIndex(
      current: _currentPage,
      length: _currentPack.length,
      loop: tts.loopDeck,
    );
    if (next == null) {
      _autoPlayActive = false;
      _autoPlayPaused = true;
      if (mounted) setState(() {});
      return;
    }
    if (!_pageController.hasClients) return;
    _autoPlayAdvancing = true;
    try {
      if (!mounted) return;
      if (ReduceMotion.of(context)) {
        _pageController.jumpToPage(next);
      } else {
        await _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    } finally {
      _autoPlayAdvancing = false;
    }
    if (!mounted || gen != _autoPlayGen) return;
    _autoPlayActive = false;
    _maybeStartAutoPlay();
  }

  void _prefetchVisibleVoice() {
    if (_currentPack.isEmpty) return;
    final tts = context.read<TtsProvider>();
    if (!tts.voiceEnabled) return;
    final start = _currentPage.clamp(0, _currentPack.length - 1);
    unawaited(tts.prefetch(_currentPack[start].text));
    if (start + 1 < _currentPack.length) {
      unawaited(tts.prefetch(_currentPack[start + 1].text));
    }
  }

  Future<void> _onCategoryChanged(AffirmationCategory? category) async {
    // Cancel any pending auto-read so the previous pack's text doesn't speak.
    _autoReadDebounce?.cancel();
    _stopAutoPlay(stopSpeech: true);
    setState(() => _readyForAutoRead = false);
    final seed = DateTime.now().millisecondsSinceEpoch;
    final pack = await _affirmationsService.getRandomPack(
        category: category, count: 5, seed: seed);
    if (!mounted) return;
    setState(() {
      _selectedCategory = category;
      _currentPack = pack;
      _currentPage = 0;
      _pageIndex.value = 0;
    });
    _pageController.jumpToPage(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _readyForAutoRead = true);
      _scheduleDeckSnap();
      _prefetchVisibleVoice();
      _speakCurrentIfAutoRead();
      if (!_autoPlayPaused) _maybeStartAutoPlay();
    });
  }

  void _onPageChanged(int index) {
    // Keep the page dots in sync without rebuilding the whole Home tree
    // while the deck is still moving.
    _currentPage = index;
    _pageIndex.value = index;
    if (_selectedCategory == null) {
      unawaited(StorageService().setDeckPage(index, _todayString()));
    }
    _prefetchVisibleVoice();

    if (!_autoPlayAdvancing) {
      _pauseAutoPlay();
    }

    // Always cancel any pending auto-read; fast swipes coalesce to last page.
    _autoReadDebounce?.cancel();

    if (!_readyForAutoRead || _currentPack.isEmpty) return;
    final tts = context.read<TtsProvider>();
    if (tts.autoPlay) return;
    if (!tts.autoRead || !tts.voiceEnabled) return;

    // Speak only after the card has fully snapped onto the page.
    _autoReadDebounce = Timer(const Duration(milliseconds: 40), () {
      unawaited(_speakPageWhenSettled(index));
    });
  }

  Future<void> _speakPageWhenSettled(int index) async {
    for (var i = 0; i < 25; i++) {
      if (!mounted) return;
      _ensureSnapListener();
      final scrolling = _pageController.hasClients &&
          _pageController.position.isScrollingNotifier.value;
      final page = _pageController.hasClients ? _pageController.page : null;
      final settled = page != null && (page - index).abs() < 0.02;
      if (!scrolling && settled) break;
      if (!scrolling && !settled) _snapDeckIfIdle();
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (!mounted || !_readyForAutoRead) return;
    if (index < 0 || index >= _currentPack.length) return;
    final tts = context.read<TtsProvider>();
    if (tts.autoPlay) return;
    if (!tts.autoRead || !tts.voiceEnabled) return;
    unawaited(tts.speak(_currentPack[index].text));
  }

  // ── Ads / extra packs ─────────────────────────────────────────────────────

  Future<void> _onGetMore() async {
    HapticsService.feedback(FeedbackType.selection);
    final userProvider = context.read<UserProvider>();
    if (_adsService.isRewardedAdReady) {
      final success = await _adsService.showRewardedAd((amount) {
        _loadExtraPack();
        _showSnackBar('🎉 Unlocked 5 more affirmations!');
      });
      if (!success) {
        _checkFreeExtraPack(userProvider);
      }
      _adsService.loadRewardedAd();
    } else {
      _checkFreeExtraPack(userProvider);
    }
  }

  void _checkFreeExtraPack(UserProvider userProvider) {
    if (userProvider.progress.extraPacksToday < 1) {
      _loadExtraPack();
      userProvider.incrementExtraPacks();
      _showSnackBar('✨ Free extra pack unlocked!');
    } else {
      _showSnackBar('Ad not available. Try again later!');
    }
  }

  Future<void> _loadExtraPack() async {
    final extraPack =
        await _affirmationsService.getExtraPack(category: _selectedCategory);
    if (!mounted) return;
    final reduceMotion = ReduceMotion.of(context);
    setState(() {
      _currentPack.addAll(extraPack);
      if (reduceMotion) {
        _pageController.jumpToPage(_currentPack.length - 5);
      } else {
        _pageController.animateToPage(
          _currentPack.length - 5,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
    _prefetchVisibleVoice();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showMotionAwareSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// After Home's first frame, waits (bounded) for the poster to decode so the
  /// poster's request is not starved by the much larger video download.
  void _scheduleVideoMount(BoardVideoPreset preset) {
    if (_videoMountScheduled) return;
    _videoMountScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final poster = preset.posterAssetPath();
      if (poster != null) {
        try {
          await precacheImage(AssetImage(poster), context)
              .timeout(const Duration(seconds: 2));
        } catch (_) {}
      }
      if (!mounted) return;
      _videoMountAllowed.value = true;
    });
  }

  void _onBoardVideoUnavailable(BoardVideoPreset preset) {
    if (!mounted || _videoUnavailableThisSession.contains(preset)) return;
    if (kDebugMode) {
      debugPrint('Home: ${preset.name} unavailable this session, poster kept');
    }
    setState(() => _videoUnavailableThisSession.add(preset));
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final userProvider = context.watch<UserProvider>();
    final completedDates = userProvider.progress.completedDates;

    if (userProvider.isLoading) {
      final preset = StorageService.boardVideoPreset.value;
      if (preset == BoardVideoPreset.none) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: BoardVideoPoster(preset: preset)),
            const Positioned.fill(child: _HomeReadabilityScrim()),
            const Center(child: CircularProgressIndicator()),
          ],
        ),
      );
    }

    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          BoardVideoAutoplay.requestRetry();
          unawaited(
            context.read<SanctuaryAudioProvider>().retryAfterGesture(),
          );
        },
        child: ValueListenableBuilder<BoardVideoPreset>(
          valueListenable: StorageService.boardVideoPreset,
          builder: (context, videoPreset, _) {
            if (kDebugMode && videoPreset != BoardVideoPreset.none) {
              debugPrint(
                'Home: board video preset selected = ${videoPreset.name}',
              );
            }

            if (videoPreset != BoardVideoPreset.none) {
              _scheduleVideoMount(videoPreset);
            }

            return AnimatedBuilder(
              animation: Listenable.merge([
                StorageService.customBackgroundPath,
                StorageService.customBackgroundWeb,
                StorageService.customVideoPath,
                StorageService.customVideoWebUrl,
                StorageService.homeTitle,
                StorageService.homeTitleColor,
                StorageService.customBackgroundAlignment,
                StorageService.textBacklightEnabled,
                StorageService.backgroundGradientPreset,
              ]),
              builder: (context, _) {
                final bgPath = StorageService.customBackgroundPath.value;
                final bgWeb = StorageService.customBackgroundWeb.value;
                final align = StorageService.customBackgroundAlignment.value;
                final textBacklight = StorageService.textBacklightEnabled.value;
                final bgPreset = StorageService.backgroundGradientPreset.value;
                final videoChosen = videoPreset != BoardVideoPreset.none;
                // Poster only: never mount (or start downloading) the video.
                final reduceMotion = ReduceMotion.of(context);
                final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;

                Widget bgWidget = ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor);
                bool hasCustomBg = false;
                if (kIsWeb) {
                  if (bgWeb != null && bgWeb.isNotEmpty) {
                    try {
                      final bytes = base64Decode(bgWeb);
                      bgWidget = Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        alignment: align,
                      );
                      hasCustomBg = true;
                    } catch (_) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        unawaited(
                            StorageService().setCustomBackgroundWeb(null));
                      });
                    }
                  }
                } else {
                  if (bgPath != null && bgPath.isNotEmpty) {
                    bgWidget =
                        BackgroundImageBuilder.build(bgPath, alignment: align);
                    hasCustomBg = true;
                  }
                }

                final customVideo = kIsWeb
                    ? StorageService.customVideoWebUrl.value
                    : StorageService.customVideoPath.value;
                final hasCustomVideo =
                    customVideo != null && customVideo.isNotEmpty;
                if (hasCustomVideo) {
                  bgWidget = const ColoredBox(color: Color(0xFF1A1730));
                  hasCustomBg = true;
                } else if (!hasCustomBg && videoChosen) {
                  bgWidget = BoardVideoPoster(preset: videoPreset);
                } else if (!hasCustomBg) {
                  final g =
                      bgPreset.linearGradientFor(Theme.of(context).brightness);
                  if (g != null) {
                    bgWidget = Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(gradient: g),
                    );
                  }
                }

                // Poster or photo is visible from the first frame, so the scrim
                // (and text colors) stay fixed while the video fades in.
                final needsReadabilityScrim = hasCustomBg || videoChosen;
                final suppressPlainBackgroundTip = hasCustomBg || videoChosen;

                final readabilityShadows = homeReadabilityTextShadows(
                  needsReadabilityScrim: needsReadabilityScrim,
                  textBacklight: textBacklight,
                  brightness: Theme.of(context).brightness,
                );
                final lightBusyHeadingColor = needsReadabilityScrim &&
                        Theme.of(context).brightness == Brightness.light
                    ? Colors.white.withValues(alpha: 0.98)
                    : null;

                return Stack(
                  children: [
                    Positioned.fill(child: bgWidget),
                    if (hasCustomVideo && routeCurrent && !reduceMotion)
                      Positioned.fill(
                        child: CustomLoopVideo(
                          key: ValueKey(customVideo),
                          path: customVideo,
                        ),
                      )
                    else if (videoChosen &&
                        routeCurrent &&
                        !reduceMotion &&
                        !_videoUnavailableThisSession.contains(videoPreset))
                      Positioned.fill(
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _videoMountAllowed,
                          builder: (context, allowed, _) {
                            if (!allowed) return const SizedBox.expand();
                            return BoardVideoBackground(
                              key: ValueKey('board-video-${videoPreset.name}'),
                              preset: videoPreset,
                              onPlaybackUnavailable: () =>
                                  _onBoardVideoUnavailable(videoPreset),
                            );
                          },
                        ),
                      ),
                    if (needsReadabilityScrim)
                      const Positioned.fill(child: _HomeReadabilityScrim()),
                    const Positioned.fill(
                      child: AmbientSparkleField(density: 12),
                    ),
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final w = constraints.maxWidth;
                          final lane = w < 600
                              ? w
                              : w < 1024
                                  ? 560.0
                                  : 620.0;
                          return Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: lane),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        AppSpacing.sm,
                                        AppSpacing.lg,
                                        AppSpacing.xs,
                                        0,
                                      ),
                                      child:
                                          // ── 1. Header ─────────────────────
                                          Builder(builder: (context) {
                                        final headerInk = StorageService
                                                    .homeTitleColor.value !=
                                                null
                                            ? Color(StorageService
                                                .homeTitleColor.value!)
                                            : needsReadabilityScrim
                                                ? Colors.white
                                                    .withValues(alpha: 0.98)
                                                : colorScheme.onSurface;
                                        final iconInk = needsReadabilityScrim
                                            ? Colors.white
                                                .withValues(alpha: 0.98)
                                            : colorScheme.onSurface;
                                        // Three compact 40px actions. Equal
                                        // insets keep a custom title on the
                                        // true center without covering them.
                                        const iconCluster = 120.0;
                                        return SizedBox(
                                          height: 44,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: iconCluster,
                                                ),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment: Alignment.center,
                                                  child: Text(
                                                    StorageService
                                                        .homeTitle.value,
                                                    maxLines: 1,
                                                    softWrap: false,
                                                    overflow:
                                                        TextOverflow.visible,
                                                    textAlign: TextAlign.center,
                                                    style: textTheme
                                                        .headlineSmall
                                                        ?.copyWith(
                                                      color: headerInk,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      shadows:
                                                          readabilityShadows,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _homeHeaderIconButton(
                                                      context: context,
                                                      icon:
                                                          Icons.favorite_border,
                                                      onPressed: () => context
                                                          .push('/favorites'),
                                                      tooltip:
                                                          'Saved Affirmations',
                                                      color: iconInk,
                                                      shadows:
                                                          readabilityShadows,
                                                    ),
                                                    _homeHeaderIconButton(
                                                      context: context,
                                                      icon: _zenMode
                                                          ? Icons
                                                              .self_improvement
                                                          : Icons
                                                              .self_improvement_outlined,
                                                      onPressed: _toggleZenMode,
                                                      tooltip: _zenMode
                                                          ? 'Exit Focus Mode'
                                                          : 'Enter Focus Mode',
                                                      color: _zenMode
                                                          ? colorScheme
                                                              .secondary
                                                          : iconInk,
                                                      shadows:
                                                          readabilityShadows,
                                                    ),
                                                    _homeHeaderIconButton(
                                                      context: context,
                                                      icon: Icons.settings,
                                                      onPressed: () => context
                                                          .push('/settings'),
                                                      tooltip: 'Settings',
                                                      color: iconInk,
                                                      shadows:
                                                          readabilityShadows,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16 + AppSpacing.lg,
                                        0,
                                        16 + AppSpacing.lg,
                                        AppSpacing.lg,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (!_zenMode) ...[
                                            const SizedBox(
                                                height: AppSpacing.sm),
                                            QuietHomeActions(
                                              stayLine: _stayLine,
                                              foreground:
                                                  lightBusyHeadingColor ??
                                                      colorScheme.onSurface,
                                              textShadows: readabilityShadows,
                                            ),
                                          ],

                                          if (!_zenMode &&
                                              !suppressPlainBackgroundTip &&
                                              bgPreset ==
                                                  BackgroundGradientPreset
                                                      .none) ...[
                                            const SizedBox(
                                                height: AppSpacing.sm),
                                            Material(
                                              color: colorScheme
                                                  .surfaceContainerHighest
                                                  .withValues(alpha: 0.92),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppRadius.md),
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppRadius.md),
                                                onTap: () {
                                                  HapticsService.feedback(
                                                      FeedbackType.selection);
                                                  context
                                                      .push(AppRoutes.settings);
                                                },
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .wallpaper_outlined,
                                                        color:
                                                            colorScheme.primary,
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              'Make this screen yours',
                                                              style: textTheme
                                                                  .titleSmall
                                                                  ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                color: colorScheme
                                                                    .onSurface,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 2),
                                                            Text(
                                                              'Add a background image',
                                                              style: textTheme
                                                                  .bodySmall
                                                                  ?.copyWith(
                                                                color: colorScheme
                                                                    .onSurfaceVariant,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      Icon(
                                                        Icons.chevron_right,
                                                        color: colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],

                                          // ── 2. Daily theme, open over the room ─
                                          if (_dailyTheme.isNotEmpty) ...[
                                            const SizedBox(
                                                height: AppSpacing.md),
                                            Semantics(
                                              button: true,
                                              label: "Today's line",
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppRadius.md),
                                                onTap: () {
                                                  HapticsService.feedback(
                                                      FeedbackType.selection);
                                                  context
                                                      .push(AppRoutes.glance);
                                                },
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    vertical: AppSpacing.sm,
                                                    horizontal: AppSpacing.sm,
                                                  ),
                                                  child: AnimatedSwitcher(
                                                    duration:
                                                        ReduceMotion.of(context)
                                                            ? Duration.zero
                                                            : const Duration(
                                                                milliseconds:
                                                                    300),
                                                    child: Text(
                                                      key:
                                                          ValueKey(_dailyTheme),
                                                      _dailyTheme,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: textTheme
                                                          .headlineSmall
                                                          ?.copyWith(
                                                        color:
                                                            lightBusyHeadingColor ??
                                                                colorScheme
                                                                    .onSurface,
                                                        height: 1.35,
                                                        shadows:
                                                            readabilityShadows,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],

                                          // ── 3. Category chips + deck ────────
                                          if (!_zenMode) ...[
                                            const SizedBox(
                                                height: AppSpacing.md),
                                            CategorySelector(
                                              selectedCategory:
                                                  _selectedCategory,
                                              onCategoryChanged:
                                                  _onCategoryChanged,
                                              elevatedChipSurface:
                                                  needsReadabilityScrim,
                                            ),
                                          ] else ...[
                                            const SizedBox(
                                                height: AppSpacing.lg),
                                          ],

                                          const SizedBox(height: AppSpacing.md),
                                          SizedBox(
                                            height: 300,
                                            child: _currentPack.isEmpty
                                                ? Center(
                                                    child: Text(
                                                      'No affirmations available',
                                                      style:
                                                          textTheme.bodyMedium,
                                                    ),
                                                  )
                                                : ScrollConfiguration(
                                                    behavior:
                                                        const AppScrollBehavior(),
                                                    child: NotificationListener<
                                                        ScrollNotification>(
                                                      onNotification:
                                                          (notification) {
                                                        if (notification
                                                                is ScrollEndNotification &&
                                                            notification
                                                                    .depth ==
                                                                0) {
                                                          _scheduleDeckSnap();
                                                        }
                                                        return false;
                                                      },
                                                      child: Listener(
                                                        onPointerUp: (_) =>
                                                            _scheduleDeckSnap(),
                                                        onPointerCancel: (_) =>
                                                            _scheduleDeckSnap(),
                                                        child: PageView.builder(
                                                          controller:
                                                              _pageController,
                                                          pageSnapping: true,
                                                          physics:
                                                              const PageScrollPhysics(
                                                            parent:
                                                                ClampingScrollPhysics(),
                                                          ),
                                                          itemCount:
                                                              _currentPack
                                                                  .length,
                                                          onPageChanged:
                                                              _onPageChanged,
                                                          itemBuilder:
                                                              (context, index) {
                                                            return AffirmationCard(
                                                              affirmation:
                                                                  _currentPack[
                                                                      index],
                                                              glass: true,
                                                              textBacklightEnabled:
                                                                  textBacklight,
                                                              shareSubtitle: _selectedCategory
                                                                      ?.displayName ??
                                                                  (_currentPack[
                                                                              index]
                                                                          .categories
                                                                          .isNotEmpty
                                                                      ? _currentPack[
                                                                              index]
                                                                          .categories
                                                                          .first
                                                                          .displayName
                                                                      : null),
                                                              onSpeakWillStart:
                                                                  _onManualSpeakWillStart,
                                                              onSpeakStopped:
                                                                  _onManualSpeakStopped,
                                                              onSpeakFinished:
                                                                  _onManualSpeakFinished,
                                                            );
                                                          },
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                          ),

                                          const SizedBox(height: AppSpacing.sm),
                                          Center(
                                            child: ValueListenableBuilder<int>(
                                              valueListenable: _pageIndex,
                                              builder: (context, page, _) {
                                                return Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: List.generate(
                                                    _currentPack.length > 10
                                                        ? 10
                                                        : _currentPack.length,
                                                    (i) => Container(
                                                      margin: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 4),
                                                      width: 8,
                                                      height: 8,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: page == i
                                                            ? (needsReadabilityScrim
                                                                ? Colors.white
                                                                : colorScheme
                                                                    .primary)
                                                            : (needsReadabilityScrim
                                                                ? Colors.white
                                                                    .withValues(
                                                                        alpha:
                                                                            0.38)
                                                                : colorScheme
                                                                    .outline
                                                                    .withValues(
                                                                        alpha:
                                                                            0.3)),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                          if (context.select<TtsProvider, bool>(
                                              (t) => t.autoPlay)) ...[
                                            const SizedBox(
                                                height: AppSpacing.sm),
                                            Center(
                                              child: TextButton.icon(
                                                onPressed: () {
                                                  HapticsService.feedback(
                                                      FeedbackType.selection);
                                                  if (_autoPlayActive) {
                                                    _pauseAutoPlay();
                                                  } else {
                                                    _resumeAutoPlay();
                                                  }
                                                },
                                                icon: Icon(
                                                  _autoPlayActive
                                                      ? Icons.pause_rounded
                                                      : Icons
                                                          .play_arrow_rounded,
                                                  color: needsReadabilityScrim
                                                      ? Colors.white
                                                      : colorScheme.primary,
                                                ),
                                                label: Text(
                                                  _autoPlayActive
                                                      ? 'Pause Auto-Play'
                                                      : 'Resume Auto-Play',
                                                  style: TextStyle(
                                                    color: needsReadabilityScrim
                                                        ? Colors.white
                                                        : colorScheme.primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],

                                          // ── 4. Session actions, high contrast ─
                                          if (!_zenMode) ...[
                                            const SizedBox(
                                                height: AppSpacing.md),
                                            DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.white.withValues(
                                                        alpha:
                                                            needsReadabilityScrim
                                                                ? 0.38
                                                                : 0.0),
                                                    blurRadius: 18,
                                                    spreadRadius: 1,
                                                  ),
                                                ],
                                              ),
                                              child: FilledButton.icon(
                                                onPressed: () =>
                                                    context.push('/session'),
                                                icon: const Icon(
                                                    Icons.spa_outlined),
                                                label: const Text(
                                                    'Start Daily Session'),
                                                style: FilledButton.styleFrom(
                                                  minimumSize:
                                                      const Size.fromHeight(56),
                                                  backgroundColor:
                                                      needsReadabilityScrim
                                                          ? Colors.white
                                                              .withValues(
                                                                  alpha: 0.92)
                                                          : colorScheme.primary,
                                                  foregroundColor:
                                                      needsReadabilityScrim
                                                          ? const Color(
                                                              0xFF1A1730)
                                                          : colorScheme
                                                              .onPrimary,
                                                  textStyle: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Center(
                                              child: Text(
                                                '5-min guided session',
                                                style: textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: needsReadabilityScrim
                                                      ? Colors.white.withValues(
                                                          alpha: 0.88)
                                                      : colorScheme
                                                          .onSurfaceVariant,
                                                  shadows: readabilityShadows,
                                                ),
                                              ),
                                            ),
                                            Center(
                                              child: TextButton(
                                                onPressed: _onGetMore,
                                                child: Text(
                                                  'Get more affirmations',
                                                  style: TextStyle(
                                                    color: needsReadabilityScrim
                                                        ? Colors.white
                                                        : colorScheme.primary,
                                                    shadows: readabilityShadows,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],

                                          // ── 5. Today stays closed until asked ─
                                          if (!_zenMode) ...[
                                            const SizedBox(
                                                height: AppSpacing.sm),
                                            Center(
                                              child: TextButton(
                                                onPressed: () {
                                                  HapticsService.feedback(
                                                      FeedbackType.selection);
                                                  setState(() =>
                                                      _todayOpen = !_todayOpen);
                                                },
                                                child: Text(
                                                  _todayOpen
                                                      ? 'Hide today'
                                                      : 'Today',
                                                  style: TextStyle(
                                                    color:
                                                        lightBusyHeadingColor ??
                                                            colorScheme.primary,
                                                    shadows: readabilityShadows,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (_todayOpen) ...[
                                              const SizedBox(
                                                  height: AppSpacing.md),
                                              HomePanel(
                                                id: 'mood',
                                                child: MoodBar(
                                                  selectedMood: _selectedMood,
                                                  onMoodSelected:
                                                      _onMoodSelected,
                                                  textShadows:
                                                      readabilityShadows,
                                                  sectionTitleColor:
                                                      lightBusyHeadingColor,
                                                  chipElevatedSurface:
                                                      needsReadabilityScrim,
                                                ),
                                              ),
                                              const SizedBox(
                                                  height: AppSpacing.md),
                                              const HomePanel(
                                                id: 'energy',
                                                child: DailyFortuneCard(),
                                              ),
                                              const SizedBox(
                                                  height: AppSpacing.lg),
                                              HomePanel(
                                                id: 'progress',
                                                child: Column(
                                                  children: [
                                                    XpProgressBar(
                                                        progress: userProvider
                                                            .progress),
                                                    const SizedBox(
                                                        height: AppSpacing.md),
                                                    StreakDisplay(
                                                      streak: userProvider
                                                          .progress.streak,
                                                      textShadows:
                                                          readabilityShadows,
                                                      stressedBackdrop:
                                                          needsReadabilityScrim,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(
                                                  height: AppSpacing.lg),
                                              const HomePanel(
                                                id: 'quests',
                                                child: DailyQuestCard(),
                                              ),
                                              const SizedBox(
                                                  height: AppSpacing.lg),
                                              HomePanel(
                                                id: 'calendar',
                                                child: StreakHeatmap(
                                                    completedDates:
                                                        completedDates),
                                              ),
                                              const RestoreHomePanelsButton(),
                                            ],
                                            const SizedBox(
                                                height: AppSpacing.lg),
                                          ] else ...[
                                            const SizedBox(
                                                height: AppSpacing.xl),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (_welcomeOpen)
                      Positioned.fill(
                        child: HomeWelcome(
                          onBegin: () {
                            unawaited(StorageService().setHomeWelcomeSeen());
                            setState(() => _welcomeOpen = false);
                            _speakCurrentIfAutoRead();
                            _maybeStartAutoPlay();
                          },
                        ),
                      ),
                    // ── Zen exit FAB ─────────────────────────────────────
                    if (_zenMode)
                      Positioned(
                        bottom: 32,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: SafeArea(
                            child: FloatingActionButton.extended(
                              onPressed: _toggleZenMode,
                              backgroundColor: colorScheme.primaryContainer,
                              foregroundColor: colorScheme.onPrimaryContainer,
                              icon: const Icon(Icons.close, size: 18),
                              label: const Text('Exit Focus'),
                              elevation: 4,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Mouse/trackpad can drag [PageView] on desktop web; touch unchanged.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        ...super.dragDevices,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

// ── CategorySelector ──────────────────────────────────────────────────────────

class CategorySelector extends StatefulWidget {
  final AffirmationCategory? selectedCategory;
  final Future<void> Function(AffirmationCategory?) onCategoryChanged;
  final bool elevatedChipSurface;

  /// Home's content lane stays under this width, so categories scroll in one
  /// row and the room stays visible. Wider test surfaces can still wrap.
  static const double wrapBreakpoint = 640;

  const CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.onCategoryChanged,
    this.elevatedChipSurface = false,
  });

  @override
  State<CategorySelector> createState() => _CategorySelectorState();
}

class _CategorySelectorState extends State<CategorySelector> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _selectedChipKey = GlobalKey();
  bool _hasMoreToRight = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollHint);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScrollHint();
      _revealSelectedChip(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant CategorySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _revealSelectedChip());
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollHint);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateScrollHint() {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    final hasMore = position.maxScrollExtent > 0 &&
        position.pixels < position.maxScrollExtent - 1;
    if (hasMore != _hasMoreToRight) {
      setState(() => _hasMoreToRight = hasMore);
    }
  }

  /// Centers the selected chip when it is clipped. Drives only the horizontal
  /// row's controller so the enclosing Home page never scrolls.
  void _revealSelectedChip({bool animate = true}) {
    if (!mounted || !_scrollController.hasClients) return;
    final chip = _selectedChipKey.currentContext?.findRenderObject();
    if (chip == null || !chip.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(chip);
    if (viewport == null) return;

    final position = _scrollController.position;
    final leadingOffset = viewport.getOffsetToReveal(chip, 0).offset;
    final trailingOffset = viewport.getOffsetToReveal(chip, 1).offset;
    final fullyVisible = position.pixels >= trailingOffset - 0.5 &&
        position.pixels <= leadingOffset + 0.5;
    if (fullyVisible) return;

    final target = viewport
        .getOffsetToReveal(chip, 0.5)
        .offset
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (animate && !ReduceMotion.of(context)) {
      unawaited(position.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      ));
    } else {
      position.jumpTo(target);
    }
  }

  Widget _chip({
    required ColorScheme colorScheme,
    required AffirmationCategory? category,
    required String label,
  }) {
    final isSelected = widget.selectedCategory == category;
    final onBusyRoom = widget.elevatedChipSurface;
    final ink = isSelected || onBusyRoom ? Colors.white : colorScheme.onSurface;
    return GlassContainer(
      key: isSelected ? _selectedChipKey : null,
      borderRadius: 999,
      fill: isSelected
          ? const Color(0xFF2DD4BF).withValues(alpha: 0.42)
          : onBusyRoom
              ? Colors.white.withValues(alpha: 0.16)
              : colorScheme.surface.withValues(alpha: 0.72),
      borderColor: isSelected
          ? const Color(0xFF5EEAD4).withValues(alpha: 0.90)
          : onBusyRoom
              ? Colors.white.withValues(alpha: 0.28)
              : colorScheme.outline.withValues(alpha: 0.28),
      boxShadow: isSelected
          ? [
              BoxShadow(
                color: const Color(0xFF2DD4BF).withValues(alpha: 0.35),
                blurRadius: 12,
              ),
            ]
          : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => widget.onCategoryChanged(category),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                color: ink,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
              softWrap: false,
              overflow: TextOverflow.visible,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final chips = <Widget>[
      _chip(colorScheme: colorScheme, category: null, label: 'All'),
      for (final category in AffirmationCategory.values)
        _chip(
          colorScheme: colorScheme,
          category: category,
          label: category.displayName,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= CategorySelector.wrapBreakpoint) {
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: chips,
          );
        }

        return NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            WidgetsBinding.instance
                .addPostFrameCallback((_) => _updateScrollHint());
            return false;
          },
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              colors: [
                Colors.white,
                Colors.white,
                _hasMoreToRight ? Colors.transparent : Colors.white,
              ],
              stops: const [0, 0.86, 1],
            ).createShader(rect),
            child: ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final chip in chips)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: chip,
                      ),
                    const SizedBox(width: 28),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Darkening gradient over photo/poster/video backdrops for text contrast.
class _HomeReadabilityScrim extends StatelessWidget {
  const _HomeReadabilityScrim();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.16),
            Colors.black.withValues(alpha: 0.30),
          ],
        ),
      ),
    );
  }
}
