import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/models/sanctuary_soundscape.dart';

void main() {
  test('calm music is a persisted sanctuary loop', () {
    expect(SanctuarySoundscape.calmMusic.storageId, 'calm_music');
    expect(SanctuarySoundscape.calmMusic.label, 'Calm Music');
    expect(
      SanctuarySoundscape.calmMusic.audioFilename,
      'calm_music_loop.mp3',
    );
    expect(
      SanctuarySoundscape.fromStorageId('calm_music'),
      SanctuarySoundscape.calmMusic,
    );
  });
}
