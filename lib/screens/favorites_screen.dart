import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/models/daily_quests.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/quest_helper.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/affirmation_card.dart';
import 'package:positive_phill/widgets/board_room_background.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final AffirmationsService _service = AffirmationsService();
  List<Affirmation?> _resolved = [];
  bool _loading = true;
  List<String> _lastFavoriteIds = const [];
  UserProvider? _userProvider;
  int _resolveSeq = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<UserProvider>();
      _userProvider = p;
      p.addListener(_onUserProviderChanged);
    });
    unawaited(_resolve());
    // Quest: visit favorites screen, fire after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(completeQuest(context, QuestType.visitedFavorites));
      }
    });
  }

  @override
  void dispose() {
    _userProvider?.removeListener(_onUserProviderChanged);
    super.dispose();
  }

  void _onUserProviderChanged() {
    if (!mounted || _loading || _userProvider == null) return;
    final ids = _userProvider!.progress.favorites;
    if (listEquals(ids, _lastFavoriteIds)) return;
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    final seq = ++_resolveSeq;
    final ids = context.read<UserProvider>().progress.favorites;
    final results = await Future.wait(ids.map((id) => _service.getById(id)));
    if (!mounted || seq != _resolveSeq) return;
    setState(() {
      _resolved = results;
      _loading = false;
      _lastFavoriteIds = List<String>.from(ids);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Watch favorites so the list updates when user unfavorites
    final favorites = context.select<UserProvider, List<String>>(
      (p) => p.progress.favorites,
    );

    return BoardRoomBackground(
      builder: (context, busyBackdrop) {
        final foreground = boardRoomForeground(context, busyBackdrop);
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title:
                Text('Saved Affirmations', style: TextStyle(color: foreground)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: foreground),
              onPressed: () => context.pop(),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : favorites.isEmpty
                      ? _EmptyState(
                          colorScheme: colorScheme,
                          textTheme: textTheme,
                          foreground: foreground,
                          busyBackdrop: busyBackdrop,
                        )
                      : _FavoritesList(
                          resolved: _resolved,
                          favorites: favorites,
                        ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ColorScheme colorScheme;
  final TextTheme textTheme;

  final Color foreground;
  final bool busyBackdrop;

  const _EmptyState({
    required this.colorScheme,
    required this.textTheme,
    required this.foreground,
    required this.busyBackdrop,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border,
              size: 64,
              color: colorScheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Saved cards will rest here.',
              style: textTheme.titleMedium?.copyWith(
                color: foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Tap the heart on any affirmation to save it.',
              style: textTheme.bodyMedium?.copyWith(
                color: busyBackdrop
                    ? Colors.white.withValues(alpha: 0.82)
                    : colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesList extends StatelessWidget {
  final List<Affirmation?> resolved;
  final List<String> favorites;

  const _FavoritesList({
    required this.resolved,
    required this.favorites,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md, horizontal: AppSpacing.sm),
      itemCount: resolved.length,
      itemBuilder: (context, index) {
        final affirmation = resolved[index];
        if (affirmation == null) {
          // Placeholder for an ID that no longer resolves to a pack entry
          return Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Text(
                'Affirmation no longer available.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return AffirmationCard(
          key: ValueKey(affirmation.id),
          affirmation: affirmation,
          showActions: true,
          textBacklightEnabled: false,
          shareSubtitle: affirmation.categories.isNotEmpty
              ? affirmation.categories.first.displayName
              : null,
        );
      },
    );
  }
}
