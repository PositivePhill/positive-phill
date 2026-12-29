import 'package:flutter_test/flutter_test.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/glance_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('today key stays stable for the same calendar day', () {
    final morning = DateTime(2026, 12, 29, 8);
    final evening = DateTime(2026, 12, 29, 21);
    expect(GlanceService.todayKey(morning), '2026-12-29');
    expect(GlanceService.todayKey(evening), GlanceService.todayKey(morning));
  });

  test('today line matches the first card of the daily pack', () async {
    await AffirmationsService.preload();
    final pack = await AffirmationsService().getDailyPack();
    final line = await GlanceService().todaysLine();
    expect(pack, isNotEmpty);
    expect(line, pack.first.text);
  });
}
