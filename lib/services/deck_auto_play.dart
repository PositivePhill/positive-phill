/// Helpers for hands-free affirmation playback.
class DeckAutoPlay {
  static const Duration pauseAfterSpeech = Duration(milliseconds: 1800);

  /// Next card index, or null when playback should stop on the last card.
  static int? nextIndex({
    required int current,
    required int length,
    required bool loop,
  }) {
    if (length <= 0) return null;
    if (current < 0) return 0;
    if (current < length - 1) return current + 1;
    if (loop) return 0;
    return null;
  }

  /// Quiet reading time when voice is off.
  static Duration silentDwell(String text) {
    final words =
        text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;
    final ms = (2200 + words * 280).clamp(3500, 9000);
    return Duration(milliseconds: ms);
  }
}
