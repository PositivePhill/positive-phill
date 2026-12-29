import 'dart:io';

import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('positive_phill/glance');

/// Pushes today's line to the Android home-screen widget.
Future<void> publishGlanceWidget({
  required String line,
  required String date,
  required String room,
}) async {
  if (!Platform.isAndroid) return;
  try {
    await _channel.invokeMethod<void>('publish', {
      'line': line,
      'date': date,
      'room': room,
    });
  } on MissingPluginException {
    // Widget host is absent in unit tests and on platforms without the channel.
  } on PlatformException {
    // A widget refresh failure should not block the app.
  }
}
