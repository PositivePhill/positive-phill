// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

/// Muted looping playback of a user-picked board video on web.
class CustomLoopVideo extends StatefulWidget {
  const CustomLoopVideo({super.key, required this.path});

  /// Object URL for the stored video.
  final String path;

  @override
  State<CustomLoopVideo> createState() => _CustomLoopVideoState();
}

class _CustomLoopVideoState extends State<CustomLoopVideo> {
  late final String _viewType;
  html.VideoElement? _video;

  @override
  void initState() {
    super.initState();
    _viewType = 'custom-loop-${identityHashCode(this)}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int id) {
      final video = html.VideoElement()
        ..src = widget.path
        ..autoplay = true
        ..loop = true
        ..muted = true
        ..controls = false
        ..setAttribute('playsinline', 'true')
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover';
      _video = video;
      video.play();
      return video;
    });
  }

  @override
  void didUpdateWidget(covariant CustomLoopVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path == widget.path) return;
    final video = _video;
    if (video == null) return;
    video
      ..pause()
      ..src = widget.path
      ..load();
    video.play();
  }

  @override
  void dispose() {
    _video?.pause();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
