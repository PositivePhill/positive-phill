// ignore_for_file: avoid_web_libraries_in_flutter

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

JSObject? _sentinel;

@JS('navigator')
external JSObject get _navigator;

/// Uses the browser Screen Wake Lock when the page is allowed to keep the
/// display awake. A missing API is ignored.
Future<void> setKeepAwake(bool enabled) async {
  try {
    final wakeLock = _navigator.getProperty<JSObject?>('wakeLock'.toJS);
    if (wakeLock == null) return;
    if (enabled) {
      final request = wakeLock.callMethod<JSPromise<JSObject>>(
        'request'.toJS,
        'screen'.toJS,
      );
      _sentinel = await request.toDart;
      return;
    }
    final sentinel = _sentinel;
    _sentinel = null;
    if (sentinel != null) {
      final release = sentinel.callMethod<JSPromise<JSAny?>>('release'.toJS);
      await release.toDart;
    }
  } catch (_) {
    _sentinel = null;
  }
}
