import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/services/calm_voice.dart';

void main() {
  test('prefers a calm English voice when one is available', () {
    final picked = pickCalmEnglishVoice(const [
      {'name': 'Google Deutsch', 'locale': 'de-DE'},
      {'name': 'Google US English', 'locale': 'en-US'},
      {'name': 'Samantha', 'locale': 'en-US'},
    ]);
    expect(picked?['name'], 'Samantha');
  });

  test('falls back to the first English voice', () {
    final picked = pickCalmEnglishVoice(const [
      {'name': 'Google Deutsch', 'locale': 'de-DE'},
      {'name': 'English UK', 'locale': 'en-GB'},
    ]);
    expect(picked?['name'], 'English UK');
  });

  test('returns null when no voices exist', () {
    expect(pickCalmEnglishVoice(const []), isNull);
  });

  test('calm default speech rate is slower than the old 0.5 default', () {
    expect(calmSpeechRateDefault, lessThan(0.5));
    expect(calmVoicePreviewLine, contains('breath'));
  });
}
