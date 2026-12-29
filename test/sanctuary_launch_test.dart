import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/models/sanctuary_soundscape.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';

void main() {
  test('fresh launch starts Calm Music', () {
    final choice = SanctuaryLaunchChoice.resolve(saved: null, hasCustom: false);
    expect(choice.custom, isFalse);
    expect(choice.soundscape, SanctuarySoundscape.calmMusic);
  });

  test('saved sanctuary loop is kept on launch', () {
    final choice = SanctuaryLaunchChoice.resolve(
      saved: SanctuarySoundscape.rainfall,
      hasCustom: true,
    );
    expect(choice.custom, isFalse);
    expect(choice.soundscape, SanctuarySoundscape.rainfall);
  });

  test('custom music stays selected when no bundled loop is saved', () {
    final choice = SanctuaryLaunchChoice.resolve(saved: null, hasCustom: true);
    expect(choice.custom, isTrue);
    expect(choice.soundscape, isNull);
  });
}
