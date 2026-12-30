import 'dart:js_interop';
import 'dart:typed_data';

import 'package:positive_phill/services/storage_service.dart';

@JS('ppMedia.save')
external JSPromise<JSAny?> _save(
    JSString kind, JSUint8Array bytes, JSString mime);

@JS('ppMedia.loadUrl')
external JSPromise<JSString?> _loadUrl(JSString kind);

@JS('ppMedia.clear')
external JSPromise<JSAny?> _clear(JSString kind);

@JS('ppMedia.revokeUrl')
external void _revokeUrl(JSString url);

Future<void> saveLocalMediaBytes({
  required String kind,
  required Uint8List bytes,
  required String mime,
}) async {
  await _save(kind.toJS, bytes.toJS, mime.toJS).toDart;
}

Future<String> saveLocalMedia({
  required String kind,
  required String sourcePath,
  required String extension,
}) async {
  return sourcePath;
}

Future<String?> localMediaUrl(String kind) async {
  final url = await _loadUrl(kind.toJS).toDart;
  return url?.toDart;
}

Future<void> clearLocalMedia(String kind) async {
  await _clear(kind.toJS).toDart;
}

void revokeLocalMediaUrl(String? url) {
  if (url == null || url.isEmpty) return;
  _revokeUrl(url.toJS);
}

Future<void> restoreCustomMediaUrls() async {
  StorageService.customVideoWebUrl.value = await localMediaUrl('video');
  StorageService.customMusicWebUrl.value = await localMediaUrl('music');
}
