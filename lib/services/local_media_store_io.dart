import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Copies a picked file into app storage and returns the saved path.
Future<String> saveLocalMedia({
  required String kind,
  required String sourcePath,
  required String extension,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final dest = path.join(dir.path, '${kind}_$stamp$extension');
  await File(sourcePath).copy(dest);
  return dest;
}

Future<String?> localMediaUrl(String kind) async => null;

Future<void> clearLocalMedia(String kind) async {}

void revokeLocalMediaUrl(String? url) {}

Future<void> restoreCustomMediaUrls() async {}

Future<void> saveLocalMediaBytes({
  required String kind,
  required Uint8List bytes,
  required String mime,
}) async {}
