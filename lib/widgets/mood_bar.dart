import 'dart:async';

import 'package:flutter/material.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/theme.dart';

enum DailyMood {
  hopeful,
  calm,
  focused,
  motivated,
  overwhelmed,
  tired;

  String get label {
    switch (this) {
      case DailyMood.hopeful:
        return 'Hopeful';
      case DailyMood.calm:
        return 'Calm';
      case DailyMood.focused:
        return 'Focused';
      case DailyMood.motivated:
        return 'Motivated';
      case DailyMood.overwhelmed:
        return 'Overwhelmed';
      case DailyMood.tired:
        return 'Tired';
    }
  }

  String get emoji {
    switch (this) {
      case DailyMood.hopeful:
        return '🌤';
      case DailyMood.calm:
        return '😌';
      case DailyMood.focused:
        return '🔥';
      case DailyMood.motivated:
        return '💪';
      case DailyMood.overwhelmed:
        return '😵';
      case DailyMood.tired:
        return '😴';
    }
  }

  /// The affirmation category most helpful for this mood
  AffirmationCategory get suggestedCategory {
    switch (this) {
      case DailyMood.hopeful:
        return AffirmationCategory.gratitude;
      case DailyMood.calm:
        return AffirmationCategory.calm;
      case DailyMood.focused:
        return AffirmationCategory.focus;
      case DailyMood.motivated:
        return AffirmationCategory.confidence;
      case DailyMood.overwhelmed:
        return AffirmationCategory.healing;
      case DailyMood.tired:
        return AffirmationCategory.calm;
    }
  }
}

class MoodBar extends StatelessWidget {
  final DailyMood? selectedMood;
  final Future<void> Function(DailyMood) onMoodSelected;
  final List<Shadow>? textShadows;

  /// When set (e.g. light mode + scrim), overrides heading color for contrast.
  final Color? sectionTitleColor;

  /// Slightly opaque chip fill for readability on busy backdrops.
  final bool chipElevatedSurface;

  const MoodBar({
    super.key,
    required this.selectedMood,
    required this.onMoodSelected,
    this.textShadows,
    this.sectionTitleColor,
    this.chipElevatedSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Centered, stronger label that survives custom backgrounds
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Center(
            child: Text(
              'How are you feeling today?',
              style: textTheme.titleSmall?.copyWith(
                color: sectionTitleColor ?? colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                shadows: textShadows,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: DailyMood.values.map((mood) {
            final isSelected = selectedMood == mood;
            return ChoiceChip(
              label: Text(
                '${mood.emoji} ${mood.label}',
                style: textTheme.bodySmall?.copyWith(
                  color: isSelected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurface,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
                // Wrap fits each chip on one line; only very large text on
                // narrow screens breaks the label at the space.
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 2,
                overflow: TextOverflow.visible,
              ),
              labelPadding: const EdgeInsets.symmetric(horizontal: 6),
              selected: isSelected,
              onSelected: (_) => unawaited(onMoodSelected(mood)),
              selectedColor: colorScheme.secondaryContainer,
              backgroundColor: chipElevatedSurface
                  ? colorScheme.surfaceContainerHigh
                  : colorScheme.surface,
            );
          }).toList(),
        ),
      ],
    );
  }
}
