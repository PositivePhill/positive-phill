import 'dart:io';

import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('positive_phill/stay');

/// Keeps the phone screen on while Stay is open.
Future<void> setKeepAwake(bool enabled) async {
  if (!Platform.isAndroid && !Platform.isIOS) return;
  try {
    await _channel.invokeMethod<void>('keepAwake', enabled);
  } on MissingPluginException {
    // Channel is absent in unit tests.
  } on PlatformException {
    // A keep-awake failure should not block Stay.
  }
}
