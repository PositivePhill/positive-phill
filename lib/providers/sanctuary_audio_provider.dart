import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:positive_phill/models/sanctuary_soundscape.dart';
import 'package:positive_phill/services/sanctuary_audio_service.dart';
import 'package:positive_phill/services/storage_service.dart';

/// What launch playback should start, from the last saved choice.
class SanctuaryLaunchChoice {
  const SanctuaryLaunchChoice.soundscape(this.soundscape) : custom = false;
  const SanctuaryLaunchChoice.custom()
      : soundscape = null,
        custom = true;

  final SanctuarySoundscape? soundscape;
  final bool custom;

  /// Saved loop wins. Custom music plays when that was the last choice.
  /// A fresh install starts Calm Music.
  static SanctuaryLaunchChoice resolve({
    required SanctuarySoundscape? saved,
    required bool hasCustom,
  }) {
    if (saved != null) return SanctuaryLaunchChoice.soundscape(saved);
    if (hasCustom) return const SanctuaryLaunchChoice.custom();
    return const SanctuaryLaunchChoice.soundscape(SanctuarySoundscape.calmMusic);
  }
}

/// Global ambience for Sanctuary Sounds. Starts on launch, then follows
/// the song the user picks, including their own uploaded track.
class SanctuaryAudioProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  final SanctuaryAudioService _service = SanctuaryAudioService();

  SanctuarySoundscape? _selectedSoundscape;
  double _volume = 0.45;
  bool _isPlaying = false;
  bool _loaded = false;
  bool _launchStarted = false;
  bool _awaitingGesture = false;
  bool _customSelected = false;

  SanctuarySoundscape? get selectedSoundscape => _selectedSoundscape;
  double get volume => _volume;
  bool get isPlaying => _isPlaying;
  bool get isLoaded => _loaded;
  bool get awaitingGesture => _awaitingGesture;
  bool get customSelected => _customSelected;

  SanctuaryAudioProvider() {
    unawaited(_loadPersistedOnly());
  }

  bool get _hasCustom {
    if (kIsWeb) {
      return StorageService.customMusicWebUrl.value?.isNotEmpty ?? false;
    }
    return StorageService.customMusicPath.value?.isNotEmpty ?? false;
  }

  Future<void> _loadPersistedOnly() async {
    try {
      _volume = await _storage.getSanctuaryVolume();
      final raw = await _storage.getSanctuarySoundscape();
      final parsed = SanctuarySoundscape.fromStorageId(raw);
      if (raw != null && raw.trim().isNotEmpty && parsed == null) {
        await _storage.setSanctuarySoundscape(null);
      }
      _selectedSoundscape = parsed;
      _customSelected = parsed == null && _hasCustom;
    } catch (e) {
      debugPrint('SanctuaryAudioProvider.load failed: $e');
      _volume = 0.45;
      _selectedSoundscape = null;
      _customSelected = false;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _waitUntilLoaded() async {
    if (_loaded) return;
    final done = Completer<void>();
    void listener() {
      if (_loaded && !done.isCompleted) done.complete();
    }

    addListener(listener);
    if (_loaded && !done.isCompleted) done.complete();
    try {
      await done.future.timeout(const Duration(seconds: 4));
    } catch (_) {}
    removeListener(listener);
  }

  /// Starts the saved song, or Calm Music, when Home opens.
  Future<void> startOnLaunch() async {
    if (_launchStarted) return;
    _launchStarted = true;
    // Widget tests have no audio plugin, and a missing player channel
    // fails the test even when playback is caught and ignored.
    if (WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding')) {
      return;
    }
    await _waitUntilLoaded();
    final choice = SanctuaryLaunchChoice.resolve(
      saved: _selectedSoundscape,
      hasCustom: _customSelected || (_selectedSoundscape == null && _hasCustom),
    );
    if (choice.custom) {
      await playCustom();
      return;
    }
    await play(choice.soundscape ?? SanctuarySoundscape.calmMusic);
  }

  /// Browsers may block launch playback until the first tap.
  Future<void> retryAfterGesture() async {
    if (_isPlaying || !_awaitingGesture) return;
    if (_customSelected) {
      await playCustom();
      return;
    }
    await play(_selectedSoundscape ?? SanctuarySoundscape.calmMusic);
  }

  Future<bool> play(SanctuarySoundscape sound) async {
    _selectedSoundscape = sound;
    _customSelected = false;
    await _storage.setSanctuarySoundscape(sound.storageId);
    final started = await _service.play(sound, _volume);
    _isPlaying = started;
    _awaitingGesture = !started;
    notifyListeners();
    return started;
  }

  Future<bool> playCustom() async {
    _selectedSoundscape = null;
    _customSelected = true;
    await _storage.setSanctuarySoundscape(null);
    var started = false;
    if (kIsWeb) {
      final url = StorageService.customMusicWebUrl.value;
      if (url == null || url.isEmpty) {
        _isPlaying = false;
        _awaitingGesture = false;
        notifyListeners();
        return false;
      }
      started = await _service.playUrl(url, _volume);
    } else {
      final path = StorageService.customMusicPath.value;
      if (path == null || path.isEmpty) {
        _isPlaying = false;
        _awaitingGesture = false;
        notifyListeners();
        return false;
      }
      started = await _service.playFile(path, _volume);
    }
    _isPlaying = started;
    _awaitingGesture = !started;
    notifyListeners();
    return started;
  }

  Future<void> stop() async {
    await _service.stop();
    _isPlaying = false;
    _awaitingGesture = false;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    final v = value.clamp(0.0, 1.0);
    _volume = v;
    notifyListeners();
    await _storage.setSanctuaryVolume(v);
    await _service.setVolume(v);
  }

  /// Human-readable subtitle for Settings and Home.
  String settingsSubtitle() {
    if (_awaitingGesture) return 'Tap to start music';
    if (_customSelected || (_selectedSoundscape == null && _hasCustom)) {
      if (_isPlaying) return 'Your music · playing';
      if (_hasCustom) return 'Your music';
    }
    if (_selectedSoundscape == null) {
      return 'Off';
    }
    final label = _selectedSoundscape!.label;
    if (_isPlaying) return '$label · playing';
    return label;
  }

  @override
  void dispose() {
    unawaited(_service.disposeAsync());
    super.dispose();
  }
}
