import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/models/daily_quests.dart';
import 'package:positive_phill/providers/quest_provider.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/home_panel.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

class DailyQuestCard extends StatelessWidget {
  const DailyQuestCard({super.key});

  @override
  Widget build(BuildContext context) {
    final quests = context.select<QuestProvider, DailyQuests>((p) => p.quests);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<double>(
      valueListenable: StorageService.panelOpacity,
      builder: (context, _, __) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: glassFill(context),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daily Quests',
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${quests.completed.length}/${QuestType.values.length}',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ...QuestType.values.map((type) {
                final done = quests.isCompleted(type);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: ReduceMotion.of(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 250),
                        child: Icon(
                          done
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          key: ValueKey(done),
                          color: done
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          children: [
                            Text(
                              type.label,
                              softWrap: true,
                              style: textTheme.bodySmall?.copyWith(
                                color: done
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.onSurface,
                                decoration:
                                    done ? TextDecoration.lineThrough : null,
                                decorationColor: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '+5 XP',
                              style: textTheme.labelSmall?.copyWith(
                                color: done
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (quests.allComplete) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm, horizontal: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'All quests done! +15 XP bonus earned',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                          softWrap: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
