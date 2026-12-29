import 'dart:js_interop';

@JS('ppKokoro.load')
external JSPromise<JSAny?> _kokoroLoad();

@JS('ppKokoro.speak')
external JSPromise<JSAny?> _kokoroSpeak(JSString text, JSString voice);

@JS('ppKokoro.prefetch')
external JSPromise<JSAny?> _kokoroPrefetch(JSString text, JSString voice);

@JS('ppKokoro.stop')
external void _kokoroStop();

/// Browser Kokoro voice. The quantized model ships with the web app.
class KokoroVoice {
  static bool get supported => true;

  static Future<bool> download() async {
    try {
      await _kokoroLoad().toDart;
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> prepare() => download();

  static Future<void> speak(String text) async {
    await _kokoroSpeak(text.toJS, 'af_heart'.toJS).toDart;
  }

  static Future<void> prefetch(String text) async {
    final line = text.trim();
    if (line.isEmpty) return;
    try {
      await _kokoroPrefetch(line.toJS, 'af_heart'.toJS).toDart;
    } catch (_) {
      // Prefetch is best-effort. Speak still generates on tap if needed.
    }
  }

  static void stop() => _kokoroStop();
}
