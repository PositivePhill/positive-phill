import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/glance_widget_stub.dart'
    if (dart.library.io) 'package:positive_phill/services/glance_widget_io.dart';
import 'package:positive_phill/services/storage_service.dart';

/// Today's glance line, stable for the calendar day.
class GlanceService {
  GlanceService({AffirmationsService? affirmations})
      : _affirmations = affirmations ?? AffirmationsService();

  final AffirmationsService _affirmations;

  static String todayKey([DateTime? now]) {
    final day = now ?? DateTime.now();
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return '${day.year}-$month-$date';
  }

  /// First card of today's unfiltered daily pack.
  Future<String> todaysLine() async {
    final pack = await _affirmations.getDailyPack();
    if (pack.isEmpty) {
      return 'I can take this day one calm breath at a time.';
    }
    return pack.first.text;
  }

  String get roomLabel {
    final preset = StorageService.boardVideoPreset.value;
    if (preset.displayName == 'None') return 'Positive Phill';
    return preset.displayName;
  }

  /// Saves today's line and refreshes the Android widget when one is placed.
  Future<String> publish() async {
    final line = await todaysLine();
    final date = todayKey();
    final room = roomLabel;
    await publishGlanceWidget(line: line, date: date, room: room);
    return line;
  }
}
