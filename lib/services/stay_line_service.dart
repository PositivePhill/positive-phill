import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/services/storage_service.dart';

class StayLineChoice {
  const StayLineChoice({
    required this.text,
    required this.source,
  });

  final String text;
  final String source;
}

/// Lines Stay can hold: the card in view, today's pack, and saved favorites.
class StayLineService {
  StayLineService({
    AffirmationsService? affirmations,
    GlanceService? glance,
    StorageService? storage,
  })  : _affirmations = affirmations ?? AffirmationsService(),
        _glance = glance ?? GlanceService(),
        _storage = storage ?? StorageService();

  final AffirmationsService _affirmations;
  final GlanceService _glance;
  final StorageService _storage;

  Future<String> resolve({String? preferred}) async {
    final chosen = preferred?.trim();
    if (chosen != null && chosen.isNotEmpty) {
      await remember(chosen);
      return chosen;
    }
    final saved = await _storage.getStayLineForToday(GlanceService.todayKey());
    if (saved != null) return saved;
    return _glance.todaysLine();
  }

  Future<void> remember(String line) async {
    final text = line.trim();
    if (text.isEmpty) return;
    await _storage.setStayLineForToday(GlanceService.todayKey(), text);
  }

  Future<List<StayLineChoice>> choices({String? current}) async {
    final seen = <String>{};
    final choices = <StayLineChoice>[];

    void add(String text, String source) {
      final line = text.trim();
      if (line.isEmpty || !seen.add(line)) return;
      choices.add(StayLineChoice(text: line, source: source));
    }

    final currentLine = current?.trim();
    if (currentLine != null && currentLine.isNotEmpty) {
      add(currentLine, 'This line');
    }

    final pack = await _affirmations.getDailyPack();
    for (final affirmation in pack) {
      add(affirmation.text, "Today's pack");
    }

    final progress = await _storage.loadUserProgress();
    for (final id in progress.favorites) {
      final affirmation = await _affirmations.getById(id);
      if (affirmation != null) add(affirmation.text, 'Favorite');
    }

    if (choices.isEmpty) {
      add(await _glance.todaysLine(), "Today's line");
    }
    return choices;
  }
}
