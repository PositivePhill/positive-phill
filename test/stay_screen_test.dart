import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/models/affirmation.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/screens/stay_screen.dart';
import 'package:positive_phill/services/affirmations_service.dart';

import 'helpers/test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Affirmation> pack;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AffirmationsService.preload();
    pack = await AffirmationsService().getDailyPack();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (_) async => null);
    mockSanctuaryAudioChannels();
  });

  Future<void> pumpStay(
    WidgetTester tester, {
    String? initialLine,
    double width = 430,
    double height = 932,
  }) async {
    setLogicalSize(tester, width, height: height);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => TtsProvider()),
          ChangeNotifierProvider(create: (_) => SanctuaryAudioProvider()),
        ],
        child: MaterialApp(
          home: StayScreen(initialLine: initialLine),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Loading a line…').evaluate().isEmpty &&
          find.text("Loading today's line…").evaluate().isEmpty) {
        break;
      }
    }
  }

  Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 40; i++) {
      if (finder.evaluate().isNotEmpty) return;
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('Stay shows today\'s line on a black screen with calm music',
      (tester) async {
    await pumpStay(tester);

    expect(find.text('POSITIVE PHILL'), findsOneWidget);
    expect(find.text('Play calm music'), findsOneWidget);
    expect(find.text('Switch songs or upload yours'), findsOneWidget);
    expect(find.text('Choose a line'), findsOneWidget);
    expect(find.byTooltip('Play calm music'), findsOneWidget);
    expect(find.byTooltip('Speak'), findsOneWidget);
    expect(find.byTooltip('Next line'), findsOneWidget);
    expect(find.text('Loading a line…'), findsNothing);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, Colors.black);
  });

  testWidgets('Stay can hold a chosen line from today\'s pack', (tester) async {
    expect(pack.length, greaterThan(1));

    await pumpStay(tester, initialLine: pack.first.text);
    expect(find.text(pack.first.text), findsOneWidget);

    await tester.tap(find.byTooltip('Next line'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await pumpUntilFound(tester, find.text(pack[1].text));
    expect(find.text(pack[1].text), findsOneWidget);

    await tester.tap(find.text('Choose a line'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("Today's pack"), findsWidgets);
    final chosen = find.text(pack[2].text).last;
    await tester.ensureVisible(chosen);
    await tester.tap(chosen);
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 400));
    await pumpUntilFound(tester, find.text(pack[2].text));
    expect(find.text(pack[2].text), findsOneWidget);
  });

  testWidgets('Stay keeps its controls on a short phone', (tester) async {
    await pumpStay(tester, width: 360, height: 640);
    expect(tester.takeException(), isNull);
    expect(find.text('Choose a line'), findsOneWidget);
    expect(find.byTooltip('Next line'), findsOneWidget);
    expect(find.byTooltip('Leave Stay'), findsOneWidget);
  });
}
