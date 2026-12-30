import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:positive_phill/models/background_gradient_preset.dart';
import 'package:positive_phill/models/board_video_preset.dart';
import 'package:positive_phill/models/card_look.dart';
import 'package:positive_phill/models/user_progress.dart';

class StorageService {
  static const String _userProgressKey = 'user_progress';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _reminderHourKey = 'reminder_hour';
  static const String _reminderMinuteKey = 'reminder_minute';
  static const String _customBgPathKey = 'custom_bg_path';
  static const String _customBgWebKey = 'custom_bg_web';
  static const String _customBgAlignXKey = 'custom_bg_align_x';
  static const String _customBgAlignYKey = 'custom_bg_align_y';
  static const String _textBacklightEnabledKey = 'text_backlight_enabled';
  static const String _ttsEnabledKey = 'tts_enabled';
  static const String _ttsSpeechRateKey = 'tts_speech_rate';
  static const String _ttsPitchKey = 'tts_pitch';
  static const String _ttsAutoReadKey = 'tts_auto_read';
  static const String _ttsAutoPlayKey = 'tts_auto_play';
  static const String _ttsLoopKey = 'tts_loop';
  static const String _ttsVoiceNameKey = 'tts_voice_name';
  static const String _zenModeEnabledKey = 'zen_mode_enabled';
  static const String _dailyMoodValueKey = 'daily_mood_value';
  static const String _dailyMoodDateKey = 'daily_mood_date';
  static const String _dailyQuestsKey = 'daily_quests';
  static const String _backgroundGradientPresetKey = 'bg_gradient_preset';
  static const String _boardVideoPresetKey = 'board_video_preset';
  static const String _reduceMotionKey = 'reduce_motion';
  static const String _panelOpacityKey = 'panel_opacity';
  static const String _hiddenHomePanelsKey = 'hidden_home_panels';
  static const String _stayLineKey = 'stay_line';
  static const String _stayLineDateKey = 'stay_line_date';
  static const String _cardTintKey = 'card_tint';
  static const String _cardTextSizeKey = 'card_text_size';
  static const String _homeWelcomeSeenKey = 'home_welcome_seen';
  static const String _deckPageKey = 'deck_page';
  static const String _deckPageDateKey = 'deck_page_date';

  /// Default see-through fill. 1.0 is solid.
  static const double defaultPanelOpacity = 0.46;

  static final ValueNotifier<double> panelOpacity =
      ValueNotifier<double>(defaultPanelOpacity);

  static final ValueNotifier<Set<String>> hiddenHomePanels =
      ValueNotifier<Set<String>>(<String>{});

  static const String defaultHomeTitle = 'Positive Phill';
  static final ValueNotifier<String> homeTitle =
      ValueNotifier<String>(defaultHomeTitle);
  static final ValueNotifier<int?> homeTitleColor = ValueNotifier<int?>(null);

  static final ValueNotifier<CardTint> cardTint =
      ValueNotifier<CardTint>(CardTint.theme);
  static final ValueNotifier<CardTextSize> cardTextSize =
      ValueNotifier<CardTextSize>(CardTextSize.standard);

  /// Defaults to seen so widget tests that skip launch hydration stay on Home.
  /// [hydrateHomeWelcomeOnLaunch] writes the real value before the first frame.
  static final ValueNotifier<bool> homeWelcomeSeen = ValueNotifier<bool>(true);

  static final ValueNotifier<String?> customVideoPath =
      ValueNotifier<String?>(null);
  static final ValueNotifier<String?> customVideoWebUrl =
      ValueNotifier<String?>(null);

  static final ValueNotifier<String?> customMusicPath =
      ValueNotifier<String?>(null);
  static final ValueNotifier<String?> customMusicWebUrl =
      ValueNotifier<String?>(null);

  static final ValueNotifier<bool> kokoroEnabled = ValueNotifier<bool>(false);

  /// Last chosen ambient loop id (`SanctuarySoundscape.storageId`).
  /// Playing state is not persisted.
  static const String sanctuarySoundscape = 'sanctuary_soundscape';

  /// Ambience volume clamped 0–1 when stored.
  static const String sanctuaryVolume = 'sanctuary_volume';

  static final ValueNotifier<String?> customBackgroundPath =
      ValueNotifier<String?>(null);
  static final ValueNotifier<String?> customBackgroundWeb =
      ValueNotifier<String?>(null);
  static final ValueNotifier<Alignment> customBackgroundAlignment =
      ValueNotifier<Alignment>(Alignment.center);
  static final ValueNotifier<bool> textBacklightEnabled =
      ValueNotifier<bool>(true);
  static final ValueNotifier<BackgroundGradientPreset>
      backgroundGradientPreset =
      ValueNotifier<BackgroundGradientPreset>(BackgroundGradientPreset.none);

  static final ValueNotifier<BoardVideoPreset> boardVideoPreset =
      ValueNotifier<BoardVideoPreset>(BoardVideoPreset.none);

  /// In-app Reduce Motion preference only; system accessibility settings are
  /// combined with it by `ReduceMotion`. Unset means off.
  static final ValueNotifier<bool> reduceMotion = ValueNotifier<bool>(false);

  /// Keys whose presence proves this device has run the app before.
  /// `theme_mode` and `accent_preset` are owned by ThemeProvider.
  static const List<String> _installMarkerKeys = [
    _userProgressKey,
    _notificationsEnabledKey,
    _reminderHourKey,
    _reminderMinuteKey,
    _customBgPathKey,
    _customBgWebKey,
    _customBgAlignXKey,
    _customBgAlignYKey,
    _textBacklightEnabledKey,
    _ttsEnabledKey,
    _ttsSpeechRateKey,
    _ttsPitchKey,
    _ttsAutoReadKey,
    _ttsAutoPlayKey,
    _ttsLoopKey,
    _ttsVoiceNameKey,
    _zenModeEnabledKey,
    _dailyMoodValueKey,
    _dailyMoodDateKey,
    _dailyQuestsKey,
    _backgroundGradientPresetKey,
    sanctuarySoundscape,
    sanctuaryVolume,
    _reduceMotionKey,
    'theme_mode',
    'accent_preset',
  ];

  /// Call once during cold start ([main]) before [runApp] so Home (and widgets
  /// that subscribe to [boardVideoPreset]) see persisted prefs on the first frame.
  ///
  /// Must run before any provider writes prefs: the default-preset migration
  /// relies on an untouched store to recognise a fresh install.
  static Future<void> hydrateBoardVideoPresetOnLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _migrateBoardVideoDefaultIfNeeded(prefs);
    } catch (e) {
      debugPrint('Failed to migrate board_video_preset: $e');
    }
    await StorageService().getBoardVideoPreset();
  }

  /// One-time: devices without a stored preset get Ocean Calm when no other
  /// app preference exists (fresh install), otherwise an explicit `none`.
  /// A preset the person already saved is left unchanged.
  static Future<void> _migrateBoardVideoDefaultIfNeeded(
    SharedPreferences prefs,
  ) async {
    if (prefs.containsKey(_boardVideoPresetKey)) return;
    final returning = _installMarkerKeys.any(prefs.containsKey);
    final preset = returning
        ? BoardVideoPreset.none
        : BoardVideoPreset.freshInstallDefault;
    await prefs.setString(_boardVideoPresetKey, preset.storageId);
    if (kDebugMode) {
      debugPrint(
        'board_video_preset migrated: ${preset.storageId} '
        '(${returning ? 'returning install' : 'fresh install'})',
      );
    }
  }

  /// Call during cold start before [runApp] so the first Home frame never
  /// mounts background video for a user who turned motion off.
  static Future<void> hydrateReduceMotionOnLaunch() async {
    await StorageService().getReduceMotion();
  }

  static Future<void> hydratePanelLookOnLaunch() async {
    final storage = StorageService();
    await storage.getPanelOpacity();
    await storage.getHiddenHomePanels();
    await storage.getHomeTitle();
    await storage.getHomeTitleColor();
    await storage.getCardTint();
    await storage.getCardTextSize();
    await storage.getCustomVideoPath();
    await storage.getCustomMusicPath();
    await storage.getKokoroEnabled();
  }

  /// Call before the board-video migration writes its first key, so a fresh
  /// install can still be recognised. Returning installs skip the welcome.
  static Future<void> hydrateHomeWelcomeOnLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(_homeWelcomeSeenKey)) {
        final returning = _installMarkerKeys.any(prefs.containsKey);
        await prefs.setBool(_homeWelcomeSeenKey, returning);
      }
      homeWelcomeSeen.value = prefs.getBool(_homeWelcomeSeenKey) ?? true;
    } catch (e) {
      debugPrint('Failed to load home_welcome_seen: $e');
      homeWelcomeSeen.value = true;
    }
  }

  Future<double> getPanelOpacity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getDouble(_panelOpacityKey) ?? defaultPanelOpacity;
      panelOpacity.value = value.clamp(0.22, 1.0);
      return panelOpacity.value;
    } catch (e) {
      debugPrint('Failed to load panel_opacity: $e');
      return panelOpacity.value;
    }
  }

  Future<void> setPanelOpacity(double value) async {
    final clamped = value.clamp(0.22, 1.0);
    panelOpacity.value = clamped;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_panelOpacityKey, clamped);
    } catch (e) {
      debugPrint('Failed to save panel_opacity: $e');
    }
  }

  Future<Set<String>> getHiddenHomePanels() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_hiddenHomePanelsKey) ?? const <String>[];
      hiddenHomePanels.value = raw.toSet();
      return hiddenHomePanels.value;
    } catch (e) {
      debugPrint('Failed to load hidden_home_panels: $e');
      return hiddenHomePanels.value;
    }
  }

  Future<void> hideHomePanel(String id) async {
    final next = {...hiddenHomePanels.value, id};
    hiddenHomePanels.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_hiddenHomePanelsKey, next.toList());
    } catch (e) {
      debugPrint('Failed to save hidden_home_panels: $e');
    }
  }

  Future<void> restoreHomePanels() async {
    hiddenHomePanels.value = <String>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_hiddenHomePanelsKey);
    } catch (e) {
      debugPrint('Failed to clear hidden_home_panels: $e');
    }
  }

  Future<bool> getReduceMotion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(_reduceMotionKey) ?? false;
      reduceMotion.value = value;
      return value;
    } catch (e) {
      debugPrint('Failed to load reduce_motion: $e');
      return reduceMotion.value;
    }
  }

  Future<void> setReduceMotion(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_reduceMotionKey, enabled);
      reduceMotion.value = enabled;
    } catch (e) {
      debugPrint('Failed to save reduce_motion: $e');
    }
  }

  Future<UserProgress> loadUserProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_userProgressKey);

      if (jsonString == null) {
        return const UserProgress();
      }

      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return UserProgress.fromJson(json);
    } catch (e) {
      debugPrint('Failed to load user progress: $e');
      return const UserProgress();
    }
  }

  Future<void> saveUserProgress(UserProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(progress.toJson());
      await prefs.setString(_userProgressKey, jsonString);
    } catch (e) {
      debugPrint('Failed to save user progress: $e');
    }
  }

  Future<void> resetProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userProgressKey);
      await prefs.remove(_dailyMoodValueKey);
      await prefs.remove(_dailyMoodDateKey);
      await prefs.remove(_dailyQuestsKey);
    } catch (e) {
      debugPrint('Failed to reset progress: $e');
    }
  }

  Future<bool> getNotificationsEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_notificationsEnabledKey) ?? false;
    } catch (e) {
      debugPrint('Failed to load notifications enabled: $e');
      return false;
    }
  }

  Future<void> setNotificationsEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notificationsEnabledKey, value);
    } catch (e) {
      debugPrint('Failed to save notifications enabled: $e');
    }
  }

  Future<int> getReminderHour() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_reminderHourKey) ?? 9;
    } catch (e) {
      debugPrint('Failed to load reminder hour: $e');
      return 9;
    }
  }

  Future<int> getReminderMinute() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_reminderMinuteKey) ?? 0;
    } catch (e) {
      debugPrint('Failed to load reminder minute: $e');
      return 0;
    }
  }

  Future<void> setReminderTime(int hour, int minute) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_reminderHourKey, hour);
      await prefs.setInt(_reminderMinuteKey, minute);
    } catch (e) {
      debugPrint('Failed to save reminder time: $e');
    }
  }

  Future<String?> getCustomBackgroundPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_customBgPathKey);
    } catch (e) {
      debugPrint('Failed to load custom background path: $e');
      return null;
    }
  }

  Future<void> setCustomBackgroundPath(String? path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (path == null) {
        await prefs.remove(_customBgPathKey);
      } else {
        await prefs.setString(_customBgPathKey, path);
        await setCustomBackgroundAlignment(Alignment.center);
      }
      customBackgroundPath.value = path;
    } catch (e) {
      debugPrint('Failed to save custom background path: $e');
    }
  }

  Future<String?> getCustomBackgroundWeb() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_customBgWebKey);
    } catch (e) {
      debugPrint('Failed to load custom background web: $e');
      return null;
    }
  }

  Future<void> setCustomBackgroundWeb(String? base64) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (base64 == null) {
        await prefs.remove(_customBgWebKey);
      } else {
        await prefs.setString(_customBgWebKey, base64);
        await setCustomBackgroundAlignment(Alignment.center);
      }
      customBackgroundWeb.value = base64;
    } catch (e) {
      debugPrint('Failed to save custom background web: $e');
    }
  }

  Future<BackgroundGradientPreset> getBackgroundGradientPreset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_backgroundGradientPresetKey);
      final preset = BackgroundGradientPreset.fromStorage(raw);
      backgroundGradientPreset.value = preset;
      return preset;
    } catch (e) {
      debugPrint('Failed to load background gradient preset: $e');
      backgroundGradientPreset.value = BackgroundGradientPreset.none;
      return BackgroundGradientPreset.none;
    }
  }

  Future<void> setBackgroundGradientPreset(
      BackgroundGradientPreset preset) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_backgroundGradientPresetKey, preset.storageName);
      backgroundGradientPreset.value = preset;
    } catch (e) {
      debugPrint('Failed to save background gradient preset: $e');
    }
  }

  Future<BoardVideoPreset> getBoardVideoPreset() async {
    String? raw;
    try {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(_boardVideoPresetKey);
      final preset = BoardVideoPreset.fromStorageId(raw);
      final invalidStored = raw != null &&
          raw.trim().isNotEmpty &&
          preset == BoardVideoPreset.none;
      if (invalidStored) {
        await prefs.setString(
          _boardVideoPresetKey,
          BoardVideoPreset.none.storageId,
        );
      }
      final previous = boardVideoPreset.value;
      boardVideoPreset.value = preset;
      if (kDebugMode && preset != previous) {
        debugPrint(
          'StorageService hydrated board video preset: ${preset.name}',
        );
      }
      return preset;
    } catch (e) {
      debugPrint('Failed to load board_video_preset: $e');
      boardVideoPreset.value = BoardVideoPreset.none;
      return BoardVideoPreset.none;
    }
  }

  Future<void> setBoardVideoPreset(BoardVideoPreset preset) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // `none` is stored explicitly so an absent key always means "never set".
      await prefs.setString(_boardVideoPresetKey, preset.storageId);
      boardVideoPreset.value = preset;
      if (kDebugMode) {
        debugPrint('setBoardVideoPreset saved: ${preset.storageId}');
      }
    } catch (e) {
      debugPrint('Failed to save board_video_preset: $e');
    }
  }

  Future<Alignment> getCustomBackgroundAlignment() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final x = prefs.getDouble(_customBgAlignXKey) ?? 0.0;
      final y = prefs.getDouble(_customBgAlignYKey) ?? 0.0;
      final align = Alignment(
        x.clamp(-1.0, 1.0),
        y.clamp(-1.0, 1.0),
      );
      customBackgroundAlignment.value = align;
      return align;
    } catch (e) {
      debugPrint('Failed to load custom background alignment: $e');
      return Alignment.center;
    }
  }

  Future<void> setCustomBackgroundAlignment(Alignment align) async {
    try {
      final x = align.x.clamp(-1.0, 1.0);
      final y = align.y.clamp(-1.0, 1.0);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_customBgAlignXKey, x);
      await prefs.setDouble(_customBgAlignYKey, y);
      customBackgroundAlignment.value = Alignment(x, y);
    } catch (e) {
      debugPrint('Failed to save custom background alignment: $e');
    }
  }

  Future<bool> getTextBacklightEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(_textBacklightEnabledKey) ?? true;
      textBacklightEnabled.value = value;
      return value;
    } catch (e) {
      debugPrint('Failed to load text backlight: $e');
      return true;
    }
  }

  Future<void> setTextBacklightEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_textBacklightEnabledKey, enabled);
      textBacklightEnabled.value = enabled;
    } catch (e) {
      debugPrint('Failed to save text backlight: $e');
    }
  }

  Future<bool> getTtsEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_ttsEnabledKey) ?? true;
    } catch (e) {
      debugPrint('Failed to load tts enabled: $e');
      return true;
    }
  }

  Future<void> setTtsEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_ttsEnabledKey, value);
    } catch (e) {
      debugPrint('Failed to save tts enabled: $e');
    }
  }

  Future<double> getTtsSpeechRate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(_ttsSpeechRateKey) ?? 0.50;
    } catch (e) {
      debugPrint('Failed to load tts speech rate: $e');
      return 0.50;
    }
  }

  Future<void> setTtsSpeechRate(double value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_ttsSpeechRateKey, value);
    } catch (e) {
      debugPrint('Failed to save tts speech rate: $e');
    }
  }

  Future<double> getTtsPitch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(_ttsPitchKey) ?? 1.0;
    } catch (e) {
      debugPrint('Failed to load tts pitch: $e');
      return 1.0;
    }
  }

  Future<void> setTtsPitch(double value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_ttsPitchKey, value);
    } catch (e) {
      debugPrint('Failed to save tts pitch: $e');
    }
  }

  Future<bool> getTtsAutoRead() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_ttsAutoReadKey) ?? false;
    } catch (e) {
      debugPrint('Failed to load tts auto read: $e');
      return false;
    }
  }

  Future<void> setTtsAutoRead(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_ttsAutoReadKey, value);
    } catch (e) {
      debugPrint('Failed to save tts auto read: $e');
    }
  }

  Future<bool> getTtsAutoPlay() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_ttsAutoPlayKey) ?? true;
    } catch (e) {
      debugPrint('Failed to load tts auto play: $e');
      return true;
    }
  }

  Future<void> setTtsAutoPlay(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_ttsAutoPlayKey, value);
    } catch (e) {
      debugPrint('Failed to save tts auto play: $e');
    }
  }

  Future<bool> getTtsLoop() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_ttsLoopKey) ?? false;
    } catch (e) {
      debugPrint('Failed to load tts loop: $e');
      return false;
    }
  }

  Future<void> setTtsLoop(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_ttsLoopKey, value);
    } catch (e) {
      debugPrint('Failed to save tts loop: $e');
    }
  }

  Future<String?> getTtsVoiceName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_ttsVoiceNameKey);
    } catch (e) {
      debugPrint('Failed to load tts voice name: $e');
      return null;
    }
  }

  Future<void> setTtsVoiceName(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null) {
        await prefs.remove(_ttsVoiceNameKey);
      } else {
        await prefs.setString(_ttsVoiceNameKey, value);
      }
    } catch (e) {
      debugPrint('Failed to save tts voice name: $e');
    }
  }

  Future<bool> getZenModeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_zenModeEnabledKey) ?? false;
    } catch (e) {
      debugPrint('Failed to load zen mode: $e');
      return false;
    }
  }

  Future<void> setZenModeEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_zenModeEnabledKey, value);
    } catch (e) {
      debugPrint('Failed to save zen mode: $e');
    }
  }

  // ── Mood ──────────────────────────────────────────────────────────────────

  Future<String?> getDailyMoodValue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_dailyMoodValueKey);
    } catch (e) {
      debugPrint('Failed to load daily mood value: $e');
      return null;
    }
  }

  Future<String?> getDailyMoodDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_dailyMoodDateKey);
    } catch (e) {
      debugPrint('Failed to load daily mood date: $e');
      return null;
    }
  }

  Future<void> setDailyMood(String moodName, String dateString) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dailyMoodValueKey, moodName);
      await prefs.setString(_dailyMoodDateKey, dateString);
    } catch (e) {
      debugPrint('Failed to save daily mood: $e');
    }
  }

  Future<void> clearDailyMood() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_dailyMoodValueKey);
      await prefs.remove(_dailyMoodDateKey);
    } catch (e) {
      debugPrint('Failed to clear daily mood: $e');
    }
  }

  // ── Quests ────────────────────────────────────────────────────────────────

  Future<String?> getDailyQuestsJson() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_dailyQuestsKey);
    } catch (e) {
      debugPrint('Failed to load daily quests: $e');
      return null;
    }
  }

  Future<void> setDailyQuestsJson(String json) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dailyQuestsKey, json);
    } catch (e) {
      debugPrint('Failed to save daily quests: $e');
    }
  }

  Future<void> clearDailyQuests() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_dailyQuestsKey);
    } catch (e) {
      debugPrint('Failed to clear daily quests: $e');
    }
  }

  // ── Sanctuary Sounds (ambient audio) ────────────────────────────────────

  Future<String?> getSanctuarySoundscape() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(sanctuarySoundscape);
    } catch (e) {
      debugPrint('Failed to load sanctuary_soundscape: $e');
      return null;
    }
  }

  /// Persists chosen soundscape id (`SanctuarySoundscape.storageId`).
  /// Clearing selection is not surfaced in UI v1.3. Pass null to remove key if needed later.
  Future<void> setSanctuarySoundscape(String? id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id == null || id.trim().isEmpty) {
        await prefs.remove(sanctuarySoundscape);
      } else {
        await prefs.setString(sanctuarySoundscape, id.trim());
      }
    } catch (e) {
      debugPrint('Failed to save sanctuary_soundscape: $e');
    }
  }

  Future<double> getSanctuaryVolume() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getDouble(sanctuaryVolume);
      if (v == null) return 0.45;
      return v.clamp(0.0, 1.0);
    } catch (e) {
      debugPrint('Failed to load sanctuary_volume: $e');
      return 0.45;
    }
  }

  Future<void> setSanctuaryVolume(double value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(sanctuaryVolume, value.clamp(0.0, 1.0));
    } catch (e) {
      debugPrint('Failed to save sanctuary_volume: $e');
    }
  }

  Future<void> getHomeTitle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('home_title')?.trim();
      homeTitle.value = (raw == null || raw.isEmpty) ? defaultHomeTitle : raw;
    } catch (e) {
      debugPrint('Failed to load home_title: $e');
    }
  }

  Future<void> setHomeTitle(String value) async {
    final trimmed = value.trim();
    final next = trimmed.isEmpty
        ? defaultHomeTitle
        : (trimmed.length > 28 ? trimmed.substring(0, 28) : trimmed);
    homeTitle.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (next == defaultHomeTitle) {
        await prefs.remove('home_title');
      } else {
        await prefs.setString('home_title', next);
      }
    } catch (e) {
      debugPrint('Failed to save home_title: $e');
    }
  }

  Future<void> getHomeTitleColor() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      homeTitleColor.value = prefs.getInt('home_title_color');
    } catch (e) {
      debugPrint('Failed to load home_title_color: $e');
    }
  }

  Future<void> getCardTint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      cardTint.value = CardTint.fromStorage(prefs.getString(_cardTintKey));
    } catch (e) {
      debugPrint('Failed to load card_tint: $e');
    }
  }

  Future<void> setCardTint(CardTint value) async {
    cardTint.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == CardTint.theme) {
        await prefs.remove(_cardTintKey);
      } else {
        await prefs.setString(_cardTintKey, value.storageName);
      }
    } catch (e) {
      debugPrint('Failed to save card_tint: $e');
    }
  }

  Future<void> getCardTextSize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      cardTextSize.value =
          CardTextSize.fromStorage(prefs.getString(_cardTextSizeKey));
    } catch (e) {
      debugPrint('Failed to load card_text_size: $e');
    }
  }

  Future<void> setCardTextSize(CardTextSize value) async {
    cardTextSize.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == CardTextSize.standard) {
        await prefs.remove(_cardTextSizeKey);
      } else {
        await prefs.setString(_cardTextSizeKey, value.storageName);
      }
    } catch (e) {
      debugPrint('Failed to save card_text_size: $e');
    }
  }

  Future<void> setHomeWelcomeSeen() async {
    homeWelcomeSeen.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_homeWelcomeSeenKey, true);
    } catch (e) {
      debugPrint('Failed to save home_welcome_seen: $e');
    }
  }

  /// Page in today's daily pack. A new date starts at the first card.
  Future<int> getDeckPage(String today) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_deckPageDateKey) != today) return 0;
      return prefs.getInt(_deckPageKey) ?? 0;
    } catch (e) {
      debugPrint('Failed to load deck_page: $e');
      return 0;
    }
  }

  Future<void> setDeckPage(int page, String today) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_deckPageKey, page < 0 ? 0 : page);
      await prefs.setString(_deckPageDateKey, today);
    } catch (e) {
      debugPrint('Failed to save deck_page: $e');
    }
  }

  Future<void> setHomeTitleColor(int? value) async {
    homeTitleColor.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null) {
        await prefs.remove('home_title_color');
      } else {
        await prefs.setInt('home_title_color', value);
      }
    } catch (e) {
      debugPrint('Failed to save home_title_color: $e');
    }
  }

  Future<void> getCustomVideoPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      customVideoPath.value = prefs.getString('custom_video_path');
    } catch (e) {
      debugPrint('Failed to load custom_video_path: $e');
    }
  }

  Future<void> setCustomVideoPath(String? value) async {
    customVideoPath.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove('custom_video_path');
      } else {
        await prefs.setString('custom_video_path', value);
      }
    } catch (e) {
      debugPrint('Failed to save custom_video_path: $e');
    }
  }

  Future<void> getCustomMusicPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      customMusicPath.value = prefs.getString('custom_music_path');
    } catch (e) {
      debugPrint('Failed to load custom_music_path: $e');
    }
  }

  Future<void> setCustomMusicPath(String? value) async {
    customMusicPath.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove('custom_music_path');
      } else {
        await prefs.setString('custom_music_path', value);
      }
    } catch (e) {
      debugPrint('Failed to save custom_music_path: $e');
    }
  }

  Future<void> getKokoroEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Web ships Kokoro with the app. Native builds keep the device voice.
      kokoroEnabled.value = prefs.getBool('kokoro_enabled') ?? kIsWeb;
    } catch (e) {
      debugPrint('Failed to load kokoro_enabled: $e');
    }
  }

  Future<void> setKokoroEnabled(bool value) async {
    kokoroEnabled.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('kokoro_enabled', value);
    } catch (e) {
      debugPrint('Failed to save kokoro_enabled: $e');
    }
  }

  Future<String?> getStayLineForToday(String todayKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_stayLineDateKey) != todayKey) return null;
      final line = prefs.getString(_stayLineKey)?.trim();
      if (line == null || line.isEmpty) return null;
      return line;
    } catch (e) {
      debugPrint('Failed to load stay line: $e');
      return null;
    }
  }

  Future<void> setStayLineForToday(String todayKey, String line) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_stayLineDateKey, todayKey);
      await prefs.setString(_stayLineKey, line);
    } catch (e) {
      debugPrint('Failed to save stay line: $e');
    }
  }

  Future<void> clearCustomBackground() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_customBgPathKey);
      await prefs.remove(_customBgWebKey);
      await prefs.remove(_customBgAlignXKey);
      await prefs.remove(_customBgAlignYKey);
      customBackgroundPath.value = null;
      customBackgroundWeb.value = null;
      customBackgroundAlignment.value = Alignment.center;
    } catch (e) {
      debugPrint('Failed to clear custom background: $e');
    }
  }
}
