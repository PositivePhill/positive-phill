import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/models/daily_quests.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/quest_helper.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/ads_service.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/affirmation_card.dart';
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

  @override
  void initState() {
    super.initState();
    _adsService.initialize();
    _adsService.loadInterstitialAd();
  }

  @override
  void dispose() {
    _adsService.dispose();
    super.dispose();
  }

  Future<void> _startSessionWithCategories(List<AffirmationCategory> categories) async {
    final pack = await _affirmationsService.getSessionPackForCategories(categories);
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

    setState(() {
      _sessionCompleted = true;
      _showCelebration = true;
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
                onPressed: () => context.pop(),
              ),
            ),
            body: SafeArea(
              child: _awaitingBreath
                  ? BreathPause(
                      busyBackdrop: busyBackdrop,
                      onContinue: () {
                        if (!mounted) return;
                        setState(() {
                          _awaitingBreath = false;
                          _sessionStarted = true;
                        });
                      },
                    )
                  : !_sessionStarted
                      ? CategorySelection(
                          onConfirm: _startSessionWithCategories,
                          busyBackdrop: busyBackdrop,
                        )
                      : _sessionCompleted
                          ? CompletionScreen(
                              onDone: () => context.pop(),
                              busyBackdrop: busyBackdrop,
                            )
                          : SessionContent(
                              affirmation: _sessionPack[_currentIndex],
                              currentIndex: _currentIndex,
                              totalCount: _sessionPack.length,
                              onNext: _onNext,
                              busyBackdrop: busyBackdrop,
                            ),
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
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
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
                  icon: Icon(Icons.play_arrow, color: colorScheme.onPrimary),
                  label: Text('Start Session',
                      style: TextStyle(color: colorScheme.onPrimary)),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md),
                    backgroundColor: colorScheme.primary,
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
    final bg = isSelected
        ? colorScheme.primaryContainer
        : colorScheme.surface;
    final textColor = isSelected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;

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
                  Text(category.emoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: AppSpacing.sm),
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

  const SessionContent({
    super.key,
    required this.affirmation,
    required this.currentIndex,
    required this.totalCount,
    required this.onNext,
    this.busyBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
   final textTheme = Theme.of(context).textTheme;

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
            style: textTheme.bodyMedium?.copyWith(
              color: busyBackdrop
                  ? Colors.white.withValues(alpha: 0.86)
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          AffirmationCard(
            affirmation: affirmation,
            showActions: true,
            shareSubtitle: affirmation.categories.isNotEmpty
                ? affirmation.categories.first.displayName
                : null,
          ),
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

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '🎉',
            style: const TextStyle(fontSize: 80),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Session complete',
            style: textTheme.headlineLarge?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'You showed up for yourself today.',
            style: textTheme.titleMedium?.copyWith(
              color: busyBackdrop
                  ? Colors.white.withValues(alpha: 0.86)
                  : colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('⭐', style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '+20 XP',
                      style: textTheme.headlineMedium?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🔥', style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${userProvider.progress.streak} Day Streak',
                      style: textTheme.headlineMedium?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onDone,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                backgroundColor: colorScheme.primary,
              ),
              child: Text('Done', style: TextStyle(fontSize: 18, color: colorScheme.onPrimary)),
            ),
          ),
        ],
      ),
    );
  }
}
