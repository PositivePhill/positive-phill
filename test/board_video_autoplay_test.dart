import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/widgets/board_video_autoplay.dart';

void main() {
  test('requestRetry bumps the session retry tick', () {
    final before = BoardVideoAutoplay.retryTick.value;
    BoardVideoAutoplay.requestRetry();
    expect(BoardVideoAutoplay.retryTick.value, before + 1);
  });
}
