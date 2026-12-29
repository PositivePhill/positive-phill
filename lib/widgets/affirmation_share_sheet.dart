import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/services/affirmation_share_export_service.dart';
import 'package:positive_phill/services/haptics_service.dart';
import 'package:positive_phill/theme.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';
import 'package:positive_phill/widgets/share_card_canvas.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams;

Future<void> showAffirmationShareSheet({
  required BuildContext context,
  required Affirmation affirmation,
  String? categoryLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: ReduceMotion.animationStyleOf(context),
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: AppSpacing.horizontalLg,
                child: Text(
                  'Share this line',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: SizedBox(
                  width: 216,
                  height: 270,
                  child: FittedBox(
                    child: SizedBox(
                      width: 360,
                      height: 450,
                      child: ShareCardCanvas(
                        affirmation: affirmation,
                        categoryLabel: categoryLabel,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share text'),
                subtitle: const Text('Messages, email, and more'),
                onTap: () async {
                  HapticsService.feedback(FeedbackType.selection);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  try {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: AffirmationShareExportService.shareTextBody(
                          affirmation,
                        ),
                        subject: 'Daily Affirmation',
                      ),
                    );
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showMotionAwareSnackBar(
                        const SnackBar(
                          content:
                              Text('Share failed. Try copying instead.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: const Text('Copy affirmation'),
                onTap: () async {
                  HapticsService.feedback(FeedbackType.selection);
                  await Clipboard.setData(
                    ClipboardData(text: affirmation.text),
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showMotionAwareSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Share card'),
                subtitle: const Text('A quiet image for messages and stories'),
                onTap: () async {
                  HapticsService.feedback(FeedbackType.selection);
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  final ok =
                      await AffirmationShareExportService.sharePngBestEffort(
                    context: context,
                    affirmation: affirmation,
                    categoryLabel: categoryLabel,
                  );
                  if (!context.mounted) return;
                  if (ok) {
                    messenger.showMotionAwareSnackBar(
                      SnackBar(
                        content: Text(
                          !kIsWeb
                              ? 'Image ready to share'
                              : 'Image download started',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } else {
                    messenger.showMotionAwareSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not create image. Try Share text or Copy.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      );
    },
  );
}
