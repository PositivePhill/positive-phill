import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/services/calm_voice.dart';

void main() {
  test('unset speech rate stays at the natural 0.50 pace', () {
    expect(calmSpeechRateDefault, 0.50);
    expect(calmVoicePreviewLine, contains('breath'));
  });
}
