import 'package:flutter/foundation.dart';

/// Session signal that Home should retry a muted board video after a user tap.
///
/// Browsers may block the first autoplay attempt. A later tap is a user
/// gesture, so the same muted loop can start without changing the saved preset.
class BoardVideoAutoplay {
  BoardVideoAutoplay._();

  static final ValueNotifier<int> retryTick = ValueNotifier<int>(0);

  static void requestRetry() {
    retryTick.value++;
  }
}
