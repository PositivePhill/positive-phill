import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/screens/stay_screen.dart';
import 'package:positive_phill/services/affirmations_service.dart';

import 'helpers/test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AffirmationsService.preload();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (_) async => null);
    mockSanctuaryAudioChannels();
  });

  testWidgets('Stay shows today\'s line on a black screen with calm music',
      (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => TtsProvider()),
          ChangeNotifierProvider(create: (_) => SanctuaryAudioProvider()),
        ],
        child: const MaterialApp(
          home: StayScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text("Loading today's line…").evaluate().isEmpty) break;
    }

    expect(find.text('POSITIVE PHILL'), findsOneWidget);
    expect(find.text('Play calm music'), findsOneWidget);
    expect(find.text('Switch songs or upload yours'), findsOneWidget);
    expect(find.byTooltip('Play calm music'), findsOneWidget);
    expect(find.byTooltip('Speak'), findsOneWidget);
    expect(find.text("Loading today's line…"), findsNothing);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, Colors.black);
  });
}
