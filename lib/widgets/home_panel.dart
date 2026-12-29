import 'package:flutter/material.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';

/// A Home block the person can swipe aside. Hidden panels stay hidden until
/// they ask to bring them back.
class HomePanel extends StatelessWidget {
  const HomePanel({
    super.key,
    required this.id,
    required this.child,
  });

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: StorageService.hiddenHomePanels,
      builder: (context, hidden, _) {
        if (hidden.contains(id)) return const SizedBox.shrink();
        return Dismissible(
          key: ValueKey('home-panel-$id'),
          direction: DismissDirection.horizontal,
          onDismissed: (_) {
            HapticsService.feedback(FeedbackType.selection);
            StorageService().hideHomePanel(id);
          },
          background: _swipeHint(context, Alignment.centerLeft),
          secondaryBackground: _swipeHint(context, Alignment.centerRight),
          child: child,
        );
      },
    );
  }

  Widget _swipeHint(BuildContext context, Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Icon(
          Icons.swipe,
          color:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

class RestoreHomePanelsButton extends StatelessWidget {
  const RestoreHomePanelsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: StorageService.hiddenHomePanels,
      builder: (context, hidden, _) {
        if (hidden.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: TextButton(
            onPressed: () {
              HapticsService.feedback(FeedbackType.selection);
              StorageService().restoreHomePanels();
            },
            child: Text(
              hidden.length == 1
                  ? 'Show the hidden panel'
                  : 'Show ${hidden.length} hidden panels',
            ),
          ),
        );
      },
    );
  }
}

/// Shared fill for cards that should follow the see-through control.
Color glassFill(BuildContext context, {double boost = 0}) {
  final opacity = (StorageService.panelOpacity.value + boost).clamp(0.18, 1.0);
  return Theme.of(context).colorScheme.surface.withValues(alpha: opacity);
}
