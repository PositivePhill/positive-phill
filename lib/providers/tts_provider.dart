import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:positive_phill/services/calm_voice.dart';
import 'package:positive_phill/services/storage_service.dart';

class TtsProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  final FlutterTts _tts = FlutterTts();

  bool _voiceEnabled = true;
  double _speechRate = calmSpeechRateDefault;
  double _pitch = 1.0;
  bool _autoRead = false;
  String? _selectedVoiceName;
  String? _selectedVoiceLocale;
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

  bool get voiceEnabled => _voiceEnabled;
  double get speechRate => _speechRate;
  double get pitch => _pitch;
  bool get autoRead => _autoRead;
  String? get selectedVoiceName => _selectedVoiceName;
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
    _isSpeaking = false;
    _currentText = null;
    notifyListeners();
  }

  Future<void> _loadSettings() async {
    _voiceEnabled = await _storage.getTtsEnabled();
    _speechRate = await _storage.getTtsSpeechRate();
    _pitch = await _storage.getTtsPitch();
    _autoRead = await _storage.getTtsAutoRead();
    _selectedVoiceName = await _storage.getTtsVoiceName();
    notifyListeners();
  }

  Future<void> _applySettings() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_speechRate);
      await _tts.setPitch(_pitch);
      if (_selectedVoiceName != null) {
        await _tts.setVoice({
          'name': _selectedVoiceName!,
          'locale': _selectedVoiceLocale ?? 'en-US',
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
      await _applyPreferredVoiceIfNeeded();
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

  Future<void> _applyPreferredVoiceIfNeeded() async {
    if (_selectedVoiceName != null) {
      for (final voice in _availableVoices) {
        if (voice['name'] == _selectedVoiceName) {
          _selectedVoiceLocale = voice['locale'];
          await _applySettings();
          break;
        }
      }
      return;
    }
    final preferred = pickCalmEnglishVoice(_availableVoices);
    if (preferred == null) return;
    _selectedVoiceName = preferred['name'];
    _selectedVoiceLocale = preferred['locale'];
    notifyListeners();
    await _applySettings();
  }

  Future<void> speak(String text) async {
    if (!_voiceEnabled || text.trim().isEmpty) return;
    final mySeq = ++_speakSeq;
    try {
      // Stop any in-flight speech. On web the underlying SpeechSynthesis
      // needs a brief moment after cancel() before a new speak() will
      // actually start, otherwise the browser drops the new request.
      await _tts.stop();
      // New utterance arms a fresh playback epoch after the engine stops.
      _playbackEpoch++;
      await Future<void>.delayed(const Duration(milliseconds: 80));
      // Bail out if a newer speak() request has already superseded this one.
      if (mySeq != _speakSeq) return;
      _committedPlaybackEpoch = _playbackEpoch;
      _currentText = text;
      notifyListeners();
      await _tts.speak(text.trim());
    } catch (e) {
      debugPrint('TtsProvider: speak error: $e');
      if (mySeq == _speakSeq) {
        _playbackEpoch++;
        _isSpeaking = false;
        _currentText = null;
        notifyListeners();
      }
    }
  }

  Future<void> stop() async {
    // Invalidate any in-flight speak() so its post-delay continuation aborts.
    _speakSeq++;
    _playbackEpoch++;
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('TtsProvider: stop error: $e');
    }
    _isSpeaking = false;
    _currentText = null;
    notifyListeners();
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

  Future<void> setVoice(String name, String locale) async {
    _selectedVoiceName = name;
    _selectedVoiceLocale = locale;
    notifyListeners();
    try {
      await _tts.setVoice({'name': name, 'locale': locale});
    } catch (_) {}
    await _storage.setTtsVoiceName(name);
  }

  Future<void> preview() async {
    await speak(calmVoicePreviewLine);
  }

  @override
  void dispose() {
    if (!kIsWeb) {
      _tts.stop();
    }
    super.dispose();
  }
}
