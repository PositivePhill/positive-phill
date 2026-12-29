import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:positive_phill/services/calm_voice.dart';
import 'package:positive_phill/services/kokoro_voice.dart';
import 'package:positive_phill/services/natural_voice.dart';
import 'package:positive_phill/services/storage_service.dart';

class TtsProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  final FlutterTts _tts = FlutterTts();

  bool _voiceEnabled = true;
  double _speechRate = calmSpeechRateDefault;
  double _pitch = 1.0;
  bool _autoRead = false;
  bool _autoPlay = false;
  bool _loopDeck = false;
  String? _selectedVoiceName;
  String? _selectedVoiceLocale;
  String? _autoVoiceName;
  String? _autoVoiceLocale;
  bool _isSpeaking = false;
  String? _currentText;
  List<Map<String, String>> _availableVoices = [];

  // Monotonic counter used by speak() to defeat late cancel-handler races
  // and to skip stale calls when newer requests have already taken over.
  int _speakSeq = 0;

  /// Epoch bumped when a playback ends or a new utterance is armed after
  /// stop/delay. Completion/cancel/error handlers only clear state when
  /// their epoch matches [_committedPlaybackEpoch].
  int _playbackEpoch = 0;
  int _committedPlaybackEpoch = 0;

  /// Matches the [_committedPlaybackEpoch] that was active when the engine
  /// started the current utterance. Stale end events from a previous
  /// utterance are ignored when a newer one has already been armed.
  int _playingCommittedEpoch = 0;
  Timer? _speakWatchdog;
  bool _disposed = false;

  bool get voiceEnabled => _voiceEnabled;
  double get speechRate => _speechRate;
  double get pitch => _pitch;
  bool get autoRead => _autoRead;
  bool get autoPlay => _autoPlay;
  bool get loopDeck => _loopDeck;
  String? get selectedVoiceName => _selectedVoiceName;

  /// What Settings should show: a saved choice, an auto natural voice, or default.
  String get voiceSubtitle {
    if (StorageService.kokoroEnabled.value && KokoroVoice.supported) {
      return 'Kokoro · Heart';
    }
    if (_selectedVoiceName != null) return _selectedVoiceName!;
    if (_autoVoiceName != null) return 'Natural · $_autoVoiceName';
    return 'System default';
  }

  bool get isSpeaking => _isSpeaking;
  String? get currentText => _currentText;
  List<Map<String, String>> get availableVoices => _availableVoices;

  TtsProvider() {
    _init();
  }

  Future<void> _init() async {
    await _loadSettings();
    await _applySettings();
    await _loadVoices();

    _tts.setStartHandler(() {
      _playingCommittedEpoch = _committedPlaybackEpoch;
      _isSpeaking = true;
      notifyListeners();
    });
    _tts.setCompletionHandler(() => _tryEndPlaybackFromHandler());
    _tts.setCancelHandler(() => _tryEndPlaybackFromHandler());
    _tts.setErrorHandler((_) => _tryEndPlaybackFromHandler());
  }

  void _tryEndPlaybackFromHandler() {
    if (_playingCommittedEpoch != _committedPlaybackEpoch) return;
    if (_committedPlaybackEpoch != _playbackEpoch) return;
    _clearSpeakingState();
  }

  void _clearSpeakingState() {
    _speakWatchdog?.cancel();
    _speakWatchdog = null;
    _isSpeaking = false;
    _currentText = null;
    if (!_disposed) notifyListeners();
  }

  void _armSpeakWatchdog(String text) {
    _speakWatchdog?.cancel();
    // Web speechSynthesis sometimes never fires completion. Clear the
    // speaking state so Auto-Read and Speak do not stay stuck.
    final words = text.trim().split(RegExp(r'\s+')).length;
    final ms = (1800 + words * 420).clamp(2500, 12000);
    final epoch = _committedPlaybackEpoch;
    _speakWatchdog = Timer(Duration(milliseconds: ms), () {
      if (_committedPlaybackEpoch != epoch) return;
      if (!_isSpeaking) return;
      _clearSpeakingState();
    });
  }

  Future<void> _loadSettings() async {
    _voiceEnabled = await _storage.getTtsEnabled();
    _speechRate = await _storage.getTtsSpeechRate();
    _pitch = await _storage.getTtsPitch();
    _autoRead = await _storage.getTtsAutoRead();
    _autoPlay = await _storage.getTtsAutoPlay();
    _loopDeck = await _storage.getTtsLoop();
    _selectedVoiceName = await _storage.getTtsVoiceName();
    notifyListeners();
  }

  Future<void> _applySettings() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_speechRate);
      await _tts.setPitch(_pitch);
      final voiceName = _selectedVoiceName ?? _autoVoiceName;
      final voiceLocale = _selectedVoiceName != null
          ? (_selectedVoiceLocale ?? 'en-US')
          : (_autoVoiceLocale ?? 'en-US');
      if (voiceName != null) {
        await _tts.setVoice({
          'name': voiceName,
          'locale': voiceLocale,
        });
      }
    } catch (e) {
      debugPrint('TtsProvider: failed to apply settings: $e');
    }
  }

  Future<void> _loadVoices() async {
    try {
      var parsed = await _readVoices();
      // Web voices often arrive after the first speechSynthesis lookup.
      if (parsed.isEmpty && kIsWeb) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        parsed = await _readVoices();
      }
      _availableVoices = parsed;
      notifyListeners();
      await _resolveSavedVoiceLocale();
    } catch (e) {
      debugPrint('TtsProvider: could not load voices: $e');
    }
  }

  Future<List<Map<String, String>>> _readVoices() async {
    final raw = await _tts.getVoices;
    if (raw == null) return const [];
    final parsed = <Map<String, String>>[];
    for (final v in raw) {
      if (v is Map) {
        final name = v['name']?.toString() ?? '';
        final locale = v['locale']?.toString() ?? '';
        if (name.isNotEmpty) {
          parsed.add({'name': name, 'locale': locale});
        }
      }
    }
    return parsed;
  }

  /// Keep a voice the user chose. Otherwise use a clearly natural voice when
  /// the device offers one. A plain system voice stays the fallback.
  Future<void> _resolveSavedVoiceLocale() async {
    if (_selectedVoiceName != null) {
      for (final voice in _availableVoices) {
        if (voice['name'] == _selectedVoiceName) {
          _selectedVoiceLocale = voice['locale'];
          await _applySettings();
          return;
        }
      }
      return;
    }
    final preferred = pickPreferredNaturalVoice(_availableVoices);
    _autoVoiceName = preferred?['name'];
    _autoVoiceLocale = preferred?['locale'];
    if (_autoVoiceName != null) {
      notifyListeners();
      await _applySettings();
    }
  }

  Future<void> speak(String text) async {
    if (!_voiceEnabled || text.trim().isEmpty) return;
    final mySeq = ++_speakSeq;
    try {
      // Stop any in-flight speech. On web the underlying SpeechSynthesis
      // needs a brief moment after cancel() before a new speak() will
      // actually start, otherwise the browser drops the new request.
      await _tts.stop();
      KokoroVoice.stop();
      // New utterance arms a fresh playback epoch after the engine stops.
      _playbackEpoch++;
      final useKokoro =
          StorageService.kokoroEnabled.value && KokoroVoice.supported;
      // speechSynthesis needs a brief moment after cancel() before a new
      // speak() will start. Kokoro playback does not use that engine.
      if (!useKokoro) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      // Bail out if a newer speak() request has already superseded this one.
      if (mySeq != _speakSeq) return;
      _committedPlaybackEpoch = _playbackEpoch;
      _currentText = text;
      _isSpeaking = true;
      notifyListeners();
      // Kokoro synthesis can take several seconds before audio starts.
      // The speechSynthesis watchdog would clear the speaking state too soon.
      if (!useKokoro) {
        _armSpeakWatchdog(text);
      }
      if (useKokoro) {
        try {
          await KokoroVoice.speak(text.trim());
        } catch (e) {
          // A newer swipe can stop playback before the clip starts. That is
          // not a failed reading, and Auto-Read should stay available.
          debugPrint('TtsProvider: kokoro speak ended: $e');
        }
        if (mySeq == _speakSeq) {
          _clearSpeakingState();
        }
        return;
      }
      await _tts.speak(text.trim());
    } catch (e) {
      debugPrint('TtsProvider: speak error: $e');
      if (mySeq == _speakSeq) {
        _playbackEpoch++;
        _clearSpeakingState();
      }
    }
  }

  Future<void> stop() async {
    if (_disposed) return;
    // Invalidate any in-flight speak() so its post-delay continuation aborts.
    _speakSeq++;
    _playbackEpoch++;
    try {
      await _tts.stop();
      KokoroVoice.stop();
    } catch (e) {
      debugPrint('TtsProvider: stop error: $e');
    }
    _clearSpeakingState();
  }

  Future<void> setVoiceEnabled(bool value) async {
    _voiceEnabled = value;
    if (!value) await stop();
    notifyListeners();
    await _storage.setTtsEnabled(value);
  }

  Future<void> setSpeechRate(double value) async {
    _speechRate = value;
    notifyListeners();
    try {
      await _tts.setSpeechRate(value);
    } catch (_) {}
    await _storage.setTtsSpeechRate(value);
  }

  Future<void> setPitch(double value) async {
    _pitch = value;
    notifyListeners();
    try {
      await _tts.setPitch(value);
    } catch (_) {}
    await _storage.setTtsPitch(value);
  }

  Future<void> setAutoRead(bool value) async {
    _autoRead = value;
    notifyListeners();
    await _storage.setTtsAutoRead(value);
  }

  Future<void> setAutoPlay(bool value) async {
    _autoPlay = value;
    if (!value) {
      _loopDeck = false;
      await _storage.setTtsLoop(false);
    }
    notifyListeners();
    await _storage.setTtsAutoPlay(value);
  }

  Future<void> setLoopDeck(bool value) async {
    _loopDeck = value;
    notifyListeners();
    await _storage.setTtsLoop(value);
  }

  /// Speak [text] and wait until playback finishes or is stopped.
  Future<void> speakAndWait(String text) async {
    if (!_voiceEnabled || text.trim().isEmpty) return;
    await speak(text);
    if (!_isSpeaking) return;
    final done = Completer<void>();
    void listener() {
      if (!_isSpeaking && !done.isCompleted) done.complete();
    }

    addListener(listener);
    if (!_isSpeaking) {
      removeListener(listener);
      return;
    }
    try {
      await done.future.timeout(const Duration(seconds: 24));
    } catch (_) {}
    removeListener(listener);
  }

  Future<void> setVoice(String name, String locale) async {
    _selectedVoiceName = name;
    _selectedVoiceLocale = locale;
    _autoVoiceName = null;
    _autoVoiceLocale = null;
    notifyListeners();
    try {
      await _tts.setVoice({'name': name, 'locale': locale});
    } catch (_) {}
    await _storage.setTtsVoiceName(name);
  }

  /// Drop a saved choice and use the best natural voice the device offers.
  Future<void> useBestNaturalVoice() async {
    _selectedVoiceName = null;
    _selectedVoiceLocale = null;
    await _storage.setTtsVoiceName(null);
    await _resolveSavedVoiceLocale();
    notifyListeners();
  }

  Future<void> prefetch(String text) async {
    if (!_voiceEnabled || text.trim().isEmpty) return;
    if (!(StorageService.kokoroEnabled.value && KokoroVoice.supported)) return;
    await KokoroVoice.prefetch(text.trim());
  }

  Future<void> preview() async {
    await speak(calmVoicePreviewLine);
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _speakWatchdog?.cancel();
    if (!kIsWeb) {
      _tts.stop();
    }
    super.dispose();
  }
}
