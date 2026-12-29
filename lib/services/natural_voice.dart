/// Picks the most natural English voice the device or browser already offers.
///
/// A saved user choice always wins. Auto-pick only happens when a voice name
/// clearly looks neural or premium, so a plain system voice is left alone.
Map<String, String>? pickPreferredNaturalVoice(
  List<Map<String, String>> voices,
) {
  Map<String, String>? best;
  var bestScore = 0;
  for (final voice in voices) {
    final score = naturalVoiceScore(
      voice['name'] ?? '',
      voice['locale'] ?? '',
    );
    if (score > bestScore) {
      bestScore = score;
      best = voice;
    }
  }
  // Below this, the name does not look better than the system default.
  if (bestScore < 20) return null;
  return best;
}

int naturalVoiceScore(String name, String locale) {
  final n = name.toLowerCase();
  final l = locale.toLowerCase().replaceAll('_', '-');
  if (n.isEmpty) return -1;
  if (l.isNotEmpty && !l.startsWith('en')) return -1;

  var score = 0;
  if (n.contains('natural')) score += 50;
  if (n.contains('neural')) score += 45;
  if (n.contains('premium')) score += 40;
  if (n.contains('enhanced')) score += 35;
  if (n.contains('online')) score += 18;
  if (n.contains('google') && (l.contains('us') || l.contains('gb'))) {
    score += 16;
  }
  if (n.contains('samantha') ||
      n.contains('aria') ||
      n.contains('jenny') ||
      n.contains('sonia') ||
      n.contains('libby')) {
    score += 8;
  }
  if (n.contains('compact') ||
      n.contains('espeak') ||
      n.contains('robot') ||
      n.contains('pico')) {
    score -= 40;
  }
  return score;
}
