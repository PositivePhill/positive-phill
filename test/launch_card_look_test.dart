import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/models/card_look.dart';
import 'package:positive_phill/providers/quest_provider.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/theme_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/screens/home_screen.dart';
import 'package:positive_phill/screens/settings_screen.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/storage_service.dart';

import 'helpers/test_harness.dart';

String _today() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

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
    StorageService.cardTint.value = CardTint.theme;
    StorageService.cardTextSize.value = CardTextSize.standard;
    StorageService.reduceMotion.value = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (_) async => null);
    messenger.setMockMessageHandler('plugins.flutter.io/google_mobile_ads',
        (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null));
    mockSanctuaryAudioChannels();
  });

  tearDown(() {
    StorageService.homeWelcomeSeen.value = true;
    StorageService.cardTint.value = CardTint.theme;
    StorageService.cardTextSize.value = CardTextSize.standard;
  });

  Future<void> pumpHome(WidgetTester tester) async {
    setLogicalSize(tester, 390, height: 844);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(create: (_) => TtsProvider()),
          ChangeNotifierProvider(create: (_) => QuestProvider()),
          ChangeNotifierProvider(create: (_) => SanctuaryAudioProvider()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Start Daily Session').evaluate().isNotEmpty) break;
    }
    // Poster decode uses a 2s timeout; drain it so the tree can dispose.
    await tester.pump(const Duration(seconds: 2));
  }

  test('fresh install shows the welcome once', () async {
    SharedPreferences.setMockInitialValues({});
    StorageService.homeWelcomeSeen.value = true;
    await StorageService.hydrateHomeWelcomeOnLaunch();
    expect(StorageService.homeWelcomeSeen.value, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('home_welcome_seen'), isFalse);
  });

  test('returning install skips the welcome', () async {
    SharedPreferences.setMockInitialValues({'user_progress': '{}'});
    await StorageService.hydrateHomeWelcomeOnLaunch();
    expect(StorageService.homeWelcomeSeen.value, isTrue);
  });

  test('welcome stays hidden before the board-video key is written', () async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.hydrateHomeWelcomeOnLaunch();
    await StorageService.hydrateBoardVideoPresetOnLaunch();
    expect(StorageService.homeWelcomeSeen.value, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('board_video_preset'), isTrue);
  });

  test('deck page restores only for today', () async {
    final storage = StorageService();
    await storage.setDeckPage(3, _today());
    expect(await storage.getDeckPage(_today()), 3);
    expect(await storage.getDeckPage('1999-01-01'), 0);
  });

  testWidgets('first open shows the welcome card, then Home', (tester) async {
    StorageService.homeWelcomeSeen.value = false;
    await pumpHome(tester);

    expect(find.text('Welcome'), findsOneWidget);
    expect(
      find.text(
        'Swipe the cards. Start Daily Session when you want a quiet five minutes.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Begin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Welcome'), findsNothing);
    expect(find.text('Start Daily Session'), findsOneWidget);
    expect(StorageService.homeWelcomeSeen.value, isTrue);
  });

  testWidgets('Home returns to today\'s saved card', (tester) async {
    final pack =
        await tester.runAsync(() => AffirmationsService().getDailyPack());
    expect(pack, isNotNull);
    expect(pack!.length, greaterThan(2));
    await tester.runAsync(() => StorageService().setDeckPage(2, _today()));
    await pumpHome(tester);

    final page =
        tester.widget<PageView>(find.byType(PageView)).controller!.page;
    expect(page, isNotNull);
    expect(page!.round(), 2);
    expect(find.text(pack[2].text), findsWidgets);
  });

  testWidgets('Settings can change card text and tint', (tester) async {
    setLogicalSize(tester, 390, height: 844);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(create: (_) => TtsProvider()),
          ChangeNotifierProvider(create: (_) => QuestProvider()),
          ChangeNotifierProvider(create: (_) => SanctuaryAudioProvider()),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Card text'), findsOneWidget);
    await tester.tap(find.text('Large'));
    await tester.pump();
    expect(StorageService.cardTextSize.value, CardTextSize.large);

    await tester.tap(find.byTooltip('Dusk'));
    await tester.pump();
    expect(StorageService.cardTint.value, CardTint.dusk);
  });
}
