/// Picks a calm English device voice when the user has not chosen one.
///
/// Matching is best-effort. A missing preferred name falls through to the
/// first English voice, then to no selection so the engine default can speak.
Map<String, String>? pickCalmEnglishVoice(List<Map<String, String>> voices) {
  if (voices.isEmpty) return null;

  const hints = <String>[
    'samantha',
    'google us english',
    'microsoft aria',
    'karen',
    'moira',
    'serena',
    'siri',
  ];

  final english = voices.where((voice) {
    final locale = (voice['locale'] ?? '').toLowerCase();
    return locale.startsWith('en');
  }).toList();
  final pool = english.isEmpty ? voices : english;

  for (final hint in hints) {
    for (final voice in pool) {
      final name = (voice['name'] ?? '').toLowerCase();
      if (name.contains(hint)) return voice;
    }
  }
  return pool.first;
}

/// Unset speech-rate default. Saved rates are left unchanged.
const double calmSpeechRateDefault = 0.40;

/// Preview line used by Settings.
const String calmVoicePreviewLine = 'Take a breath. You are doing well.';
