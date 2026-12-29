/// Kokoro runs in the browser. Native builds keep the best device voice.
class KokoroVoice {
  static bool get supported => false;

  static Future<bool> download() async => false;

  static Future<bool> prepare() async => false;

  static Future<void> speak(String text) async {}

  static Future<void> prefetch(String text) async {}

  static void stop() {}
}
