import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:positive_phill/models/board_video_preset.dart';
import 'package:positive_phill/platform/background_image.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/widgets/board_video_background.dart';
import 'package:positive_phill/widgets/custom_loop_video.dart';
import 'package:positive_phill/widgets/board_video_poster.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

/// Shared forest, photo, or gradient room used by Session and Reset.
///
/// Video stays muted and looping. Reduce Motion keeps the still poster.
class BoardRoomBackground extends StatefulWidget {
  const BoardRoomBackground({super.key, required this.builder});

  final Widget Function(BuildContext context, bool busyBackdrop) builder;

  @override
  State<BoardRoomBackground> createState() => _BoardRoomBackgroundState();
}

class _BoardRoomBackgroundState extends State<BoardRoomBackground> {
  bool _videoUnavailable = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<BoardVideoPreset>(
      valueListenable: StorageService.boardVideoPreset,
      builder: (context, videoPreset, _) {
        return AnimatedBuilder(
          animation: Listenable.merge([
            StorageService.customBackgroundPath,
            StorageService.customBackgroundWeb,
            StorageService.customVideoPath,
            StorageService.customVideoWebUrl,
            StorageService.customBackgroundAlignment,
            StorageService.backgroundGradientPreset,
          ]),
          builder: (context, _) {
            final bgPath = StorageService.customBackgroundPath.value;
            final bgWeb = StorageService.customBackgroundWeb.value;
            final align = StorageService.customBackgroundAlignment.value;
            final bgPreset = StorageService.backgroundGradientPreset.value;
            final videoChosen = videoPreset != BoardVideoPreset.none;
            final reduceMotion = ReduceMotion.of(context);
            final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;

            Widget bgWidget =
                ColoredBox(color: Theme.of(context).scaffoldBackgroundColor);
            var hasCustomBg = false;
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
                } catch (_) {}
              }
            } else if (bgPath != null && bgPath.isNotEmpty) {
              bgWidget = BackgroundImageBuilder.build(bgPath, alignment: align);
              hasCustomBg = true;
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
              final gradient =
                  bgPreset.linearGradientFor(Theme.of(context).brightness);
              if (gradient != null) {
                bgWidget = DecoratedBox(
                  decoration: BoxDecoration(gradient: gradient),
                  child: const SizedBox.expand(),
                );
              }
            }

            final busyBackdrop = hasCustomBg || videoChosen;
            final showVideo = videoChosen &&
                !hasCustomBg &&
                !reduceMotion &&
                routeCurrent &&
                !_videoUnavailable;

            return Stack(
              fit: StackFit.expand,
              children: [
                bgWidget,
                if (hasCustomVideo && routeCurrent && !reduceMotion)
                  CustomLoopVideo(
                    key: ValueKey(customVideo),
                    path: customVideo,
                  )
                else if (showVideo)
                  BoardVideoBackground(
                    key: ValueKey('room-video-${videoPreset.name}'),
                    preset: videoPreset,
                    onPlaybackUnavailable: () {
                      if (!mounted) return;
                      setState(() => _videoUnavailable = true);
                    },
                  ),
                if (busyBackdrop) const BoardRoomScrim(),
                widget.builder(context, busyBackdrop),
              ],
            );
          },
        );
      },
    );
  }
}

class BoardRoomScrim extends StatelessWidget {
  const BoardRoomScrim({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.28),
            Colors.black.withValues(alpha: 0.46),
          ],
        ),
      ),
    );
  }
}

Color boardRoomForeground(BuildContext context, bool busyBackdrop) {
  if (!busyBackdrop) return Theme.of(context).colorScheme.onSurface;
  return Colors.white.withValues(alpha: 0.96);
}
