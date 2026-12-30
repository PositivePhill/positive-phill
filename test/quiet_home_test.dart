import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/providers/quest_provider.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/screens/home_screen.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/services/storage_service.dart';

import 'helpers/test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'board_video_preset': 'ocean_calm',
      'tts_auto_play': false,
    });
    await AffirmationsService.preload();
    await StorageService.hydrateBoardVideoPresetOnLaunch();
    await StorageService.hydratePanelLookOnLaunch();
    StorageService.homeWelcomeSeen.value = true;
    StorageService.reduceMotion.value = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (_) async => null);
    messenger.setMockMessageHandler('plugins.flutter.io/google_mobile_ads',
        (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null));
    mockSanctuaryAudioChannels();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    double width = 390,
    double height = 844,
    double textScale = 1,
  }) async {
    setLogicalSize(tester, width, height: height);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(create: (_) => TtsProvider()),
          ChangeNotifierProvider(create: (_) => QuestProvider()),
          ChangeNotifierProvider(create: (_) => SanctuaryAudioProvider()),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, height),
              textScaler: TextScaler.linear(textScale),
            ),
            child: const HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Start Daily Session').evaluate().isNotEmpty) return;
    }
  }

  testWidgets('Home opens on the line and quiet tools, with Today closed',
      (tester) async {
    await pumpHome(tester);

    expect(find.text('Start Daily Session'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.byTooltip('Stay with a line'), findsOneWidget);
    expect(find.byTooltip('Open a short reset'), findsOneWidget);
    expect(find.text('Need a quieter minute?'), findsNothing);
    expect(find.text('Stay with a line'), findsNothing);
    expect(find.text("Today's Affirmations"), findsNothing);
    expect(find.text('Get more affirmations'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Daily Quests'), findsNothing);
    expect(find.text("Today's energy"), findsNothing);
    expect(find.byIcon(Icons.music_note_outlined), findsOneWidget);
    expect(find.byIcon(Icons.music_off_rounded), findsNothing);

    final line = await tester.runAsync(() => GlanceService().todaysLine());
    expect(line, isNotNull);
    expect(find.text(line!), findsWidgets);

    final title = tester.getRect(find.text('Positive Phill'));
    expect(title.center.dx, closeTo(195, 8),
        reason: 'custom Home title stays on the screen center');
    expect(find.byTooltip('Saved Affirmations'), findsOneWidget);
    expect(find.byTooltip('Enter Focus Mode'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.text('Favorite'), findsWidgets);
    expect(find.text('Share'), findsWidgets);
    expect(find.text('Listen'), findsWidgets);
  });

  testWidgets('choosing a category keeps the same day line', (tester) async {
    await pumpHome(tester);
    final line = await tester.runAsync(() => GlanceService().todaysLine());
    expect(line, isNotNull);
    expect(find.text(line!), findsWidgets);

    await tester.tap(find.text('Calm'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text(line), findsWidgets);
  });

  testWidgets('Today reveals mood, energy, quests, and progress',
      (tester) async {
    await pumpHome(tester, height: 1400);

    await tester.tap(find.text('Today'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Hide today'), findsOneWidget);
    expect(find.text('Daily Quests'), findsOneWidget);
    expect(find.text("Today's energy"), findsOneWidget);
  });

  testWidgets('short phone keeps the quiet tools and session button on screen',
      (tester) async {
    await pumpHome(tester, width: 360, height: 640);

    expect(tester.takeException(), isNull);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Start Daily Session'), findsOneWidget);
    await tester.ensureVisible(find.text('Start Daily Session'));
    await tester.pump();
    expect(find.text('Start Daily Session'), findsOneWidget);
  });

  testWidgets('large text keeps the quiet tools readable', (tester) async {
    await pumpHome(tester, width: 320, height: 720, textScale: 1.5);

    expect(tester.takeException(), isNull);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
  });
}
