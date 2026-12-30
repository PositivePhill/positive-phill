import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/models/user_progress.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/services/stay_line_service.dart';
import 'package:positive_phill/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AffirmationsService.preload();
  });

  test('Stay uses today\'s line until a line is chosen', () async {
    final pack = await AffirmationsService().getDailyPack();
    final service = StayLineService();
    expect(await service.resolve(), pack.first.text);
  });

  test('a preferred line is kept for the rest of the day', () async {
    final pack = await AffirmationsService().getDailyPack();
    final service = StayLineService();
    final chosen = pack[1].text;
    expect(await service.resolve(preferred: chosen), chosen);
    expect(await service.resolve(), chosen);
    expect(
      await StorageService().getStayLineForToday(GlanceService.todayKey()),
      chosen,
    );
  });

  test('choices include the current line, today\'s pack, and favorites',
      () async {
    final affirmations = AffirmationsService();
    final pack = await affirmations.getDailyPack();
    final favorite = await affirmations.getById('conf_1');
    expect(favorite, isNotNull);
    await StorageService().saveUserProgress(
      UserProgress(favorites: [favorite!.id]),
    );

    final choices = await StayLineService().choices(current: 'A line in view');
    final texts = choices.map((choice) => choice.text).toList();
    expect(texts.first, 'A line in view');
    expect(texts, containsAll(pack.map((item) => item.text)));
    expect(texts, contains(favorite.text));
  });
}
