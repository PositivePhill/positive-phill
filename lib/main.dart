import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:positive_phill/providers/sanctuary_audio_provider.dart';
import 'package:positive_phill/providers/ritual_provider.dart';
import 'package:positive_phill/providers/theme_provider.dart';
import 'package:positive_phill/providers/quest_provider.dart';
import 'package:positive_phill/providers/tts_provider.dart';
import 'package:positive_phill/providers/user_provider.dart';
import 'package:positive_phill/nav.dart';
import 'package:positive_phill/services/affirmations_service.dart';
import 'package:positive_phill/services/glance_service.dart';
import 'package:positive_phill/services/kokoro_voice.dart';
import 'package:positive_phill/services/local_media_store.dart';
import 'package:positive_phill/services/storage_service.dart';
import 'package:positive_phill/widgets/reduce_motion.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AffirmationsService.preload();
  await StorageService.hydrateHomeWelcomeOnLaunch();
  await StorageService.hydrateBoardVideoPresetOnLaunch();
  await StorageService.hydrateReduceMotionOnLaunch();
  await StorageService.hydratePanelLookOnLaunch();
  await restoreCustomMediaUrls();
  unawaited(GlanceService().publish());
  if (kIsWeb && StorageService.kokoroEnabled.value) {
    unawaited(KokoroVoice.prepare());
  }
  // Initialize Mobile Ads only on supported platforms (Android/iOS). Skip on web.
  if (!kIsWeb) {
    try {
      await MobileAds.instance.initialize();
    } catch (e) {
      debugPrint('MobileAds initialization skipped or failed: $e');
    }
  } else {
    debugPrint('Running on web: Google Mobile Ads is disabled.');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => TtsProvider()),
        ChangeNotifierProvider(create: (_) => QuestProvider()),
        ChangeNotifierProvider(create: (_) => RitualProvider()),
        ChangeNotifierProvider(create: (_) => SanctuaryAudioProvider()),
      ],
      child: ReduceMotion(
        child: Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) {
            return MaterialApp.router(
              title: 'Positive Phill',
              debugShowCheckedModeBanner: false,
              theme: themeProvider.lightThemeData,
              darkTheme: themeProvider.darkThemeData,
              themeMode: themeProvider.themeMode,
              themeAnimationDuration: ReduceMotion.of(context)
                  ? Duration.zero
                  : kThemeAnimationDuration,
              builder: ReduceMotion.appBuilder,
              routerConfig: AppRouter.router,
            );
          },
        ),
      ),
    );
  }
}
