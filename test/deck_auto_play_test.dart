import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/services/deck_auto_play.dart';

void main() {
  test('advances until the last card when loop is off', () {
    expect(
      DeckAutoPlay.nextIndex(current: 0, length: 5, loop: false),
      1,
    );
    expect(
      DeckAutoPlay.nextIndex(current: 4, length: 5, loop: false),
      isNull,
    );
  });

  test('returns to the first card when loop is on', () {
    expect(
      DeckAutoPlay.nextIndex(current: 4, length: 5, loop: true),
      0,
    );
  });

  test('silent dwell stays in a calm reading range', () {
    final short = DeckAutoPlay.silentDwell('I am calm.');
    final long = DeckAutoPlay.silentDwell(
      'I can take the next small step without rushing through this whole day.',
    );
    expect(short.inMilliseconds, inInclusiveRange(3500, 9000));
    expect(long.inMilliseconds, greaterThanOrEqualTo(short.inMilliseconds));
    expect(long.inMilliseconds, lessThanOrEqualTo(9000));
  });
}
