import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Auto-Play starts on for a fresh install', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await StorageService().getTtsAutoPlay(), isTrue);
  });

  test('a saved Auto-Play off choice is kept', () async {
    SharedPreferences.setMockInitialValues({'tts_auto_play': false});
    expect(await StorageService().getTtsAutoPlay(), isFalse);
  });
}
