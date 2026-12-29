import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/services/natural_voice.dart';

void main() {
  test('prefers a natural English voice over a plain system voice', () {
    final picked = pickPreferredNaturalVoice([
      {'name': 'English United States', 'locale': 'en-US'},
      {'name': 'Microsoft Aria Online (Natural)', 'locale': 'en-US'},
      {'name': 'Google Deutsch', 'locale': 'de-DE'},
    ]);
    expect(picked?['name'], 'Microsoft Aria Online (Natural)');
  });

  test('leaves the system default when no voice looks premium', () {
    final picked = pickPreferredNaturalVoice([
      {'name': 'English United States', 'locale': 'en-US'},
      {'name': 'espeak', 'locale': 'en-US'},
    ]);
    expect(picked, isNull);
  });

  test('ignores compact and robotic voices', () {
    expect(naturalVoiceScore('Microsoft David Compact', 'en-US'), lessThan(0));
    expect(
      naturalVoiceScore('Microsoft Aria Online (Natural)', 'en-US'),
      greaterThan(40),
    );
  });
}
