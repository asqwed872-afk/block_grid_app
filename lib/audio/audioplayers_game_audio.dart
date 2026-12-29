import 'dart:io';

import 'package:audioplayers/audioplayers.dart';

import '../game/settings_store.dart';
import 'game_audio.dart';

class AssetGameAudio implements GameAudio {
  static const _sfxPoolSize = 4;
  static const _musicAsset = 'audio/music.wav';
  static final _sfxContext = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.game,
      contentType: AndroidContentType.sonification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  final List<AudioPlayer> _sfxPool;
  final _sfxQueues = List.generate(_sfxPoolSize, (_) => Future.value(false));
  int _sfxEpoch = 0;
  final AudioPlayer _musicPlayer;
  AppSettings _settings = const AppSettings();
  Future<void> _musicQueue = Future<void>.value();
  int _nextSfx = 0;
  int? _previewIndex;
  int _previewRevision = 0;
  bool _musicStarted = false;
  bool _musicPaused = false;
  bool _suspended = false;
  bool _disposed = false;

  static AudioPlayer _createPlayer(String id) => AudioPlayer(playerId: id);

  AssetGameAudio({AudioPlayer Function(String) createPlayer = _createPlayer})
    : _sfxPool = List.generate(_sfxPoolSize, (i) => createPlayer('sfx_$i')),
      _musicPlayer = createPlayer('music');

  bool get _sfxActive =>
      !_disposed &&
      !_suspended &&
      _settings.sfxEnabled &&
      _settings.sfxVolume > 0;

  String _builtinAsset(GameSoundAction action) {
    switch (action) {
      case GameSoundAction.place:
        return 'audio/place.wav';
      case GameSoundAction.clear:
        return 'audio/clear.wav';
      case GameSoundAction.lose:
        return 'audio/lose.wav';
    }
  }

  String _customPath(GameSoundAction action) {
    switch (action) {
      case GameSoundAction.place:
        return _settings.customPlaceSoundPath;
      case GameSoundAction.clear:
        return _settings.customClearSoundPath;
      case GameSoundAction.lose:
        return _settings.customLoseSoundPath;
    }
  }

  Future<bool> _playOnPool(
    Source source, {
    double? volume,
    bool preview = false,
  }) {
    if (_disposed) return Future.value(false);
    final index = preview && _previewIndex != null
        ? _previewIndex!
        : _nextSfx++ % _sfxPool.length;
    if (preview) {
      _previewIndex = index;
    } else if (_previewIndex == index) {
      _previewIndex = null;
    }
    final revision = _previewRevision;
    final epoch = _sfxEpoch;
    // Effects can overlap on different players, but a slow start must finish
    // before another effect takes over the same player.
    return _sfxQueues[index] = _sfxQueues[index].then(
      (_) => preview && revision != _previewRevision
          ? false
          : _startEffect(
              _sfxPool[index],
              source,
              volume,
              epoch,
              validateFile: preview && source is DeviceFileSource,
            ),
    );
  }

  Future<bool> _startEffect(
    AudioPlayer player,
    Source source,
    double? volume,
    int epoch, {
    required bool validateFile,
  }) async {
    bool interrupted() => !_sfxActive || epoch != _sfxEpoch;
    if (_disposed || (!validateFile && interrupted())) return false;
    try {
      await player.stop();
      if (_disposed) return false;
      if (interrupted()) {
        if (!validateFile) return false;
        volume = 0;
      }
      final initialVolume = _settings.sfxVolume;
      await player.play(
        source,
        volume: (volume ?? initialVolume).clamp(0.0, 1.0).toDouble(),
        ctx: _sfxContext,
      );
      // A file that started successfully is valid even when a pause or
      // mute interrupts the preview. Never resume it on returning.
      if (volume == 0 || interrupted()) {
        await player.stop();
        return validateFile && !_disposed;
      }
      if (volume == null && initialVolume != _settings.sfxVolume) {
        await player.setVolume(_settings.sfxVolume);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // Only gameplay falls back to the built-in sound. Previews must report
  // the actual file's failure to the settings page.
  Future<void> _playAction(GameSoundAction action) async {
    if (!_sfxActive) return;
    final epoch = _sfxEpoch;
    final custom = _customPath(action);
    if (custom.isNotEmpty) {
      try {
        if (await File(custom).exists()) {
          if (epoch != _sfxEpoch) return;
          final ok = await _playOnPool(DeviceFileSource(custom));
          if (ok) return;
        }
      } catch (_) {
        // Fall through to the built-in sound.
      }
    }
    if (epoch != _sfxEpoch) return;
    await _playOnPool(AssetSource(_builtinAsset(action)));
  }

  @override
  Future<void> applySettings(AppSettings settings) async {
    if (_disposed) return;
    final wasAudible = _sfxActive;
    final previous = _settings;
    _settings = settings;
    if (wasAudible && !_sfxActive) _sfxEpoch++;
    await Future.wait([
      if (previous.musicEnabled != settings.musicEnabled ||
          previous.musicVolume != settings.musicVolume)
        _queueMusicUpdate(),
      if (wasAudible &&
          (!_sfxActive || previous.sfxVolume != settings.sfxVolume))
        _updatePlayingEffects(),
    ]);
  }

  Future<void> _updatePlayingEffects() async {
    await Future.wait(
      _sfxPool.map((player) async {
        try {
          if (!_sfxActive) {
            await player.stop();
          } else if (player.state == PlayerState.playing && player.volume > 0) {
            await player.setVolume(_settings.sfxVolume);
          }
        } catch (_) {
          // A missing audio output must not interrupt play.
        }
      }),
    );
  }

  // Settings changes and lifecycle events share one queue. In particular,
  // finishing an asynchronous start must not undo a later background pause.
  Future<void> _queueMusicUpdate() {
    _musicQueue = _musicQueue.then((_) => _syncMusic());
    return _musicQueue;
  }

  bool get _musicAudible =>
      !_disposed &&
      !_suspended &&
      _settings.musicEnabled &&
      _settings.musicVolume > 0;

  Future<void> _syncMusic() async {
    if (_disposed) return;
    try {
      if (!_settings.musicEnabled) {
        if (_musicStarted) await _musicPlayer.stop();
        _musicStarted = false;
        _musicPaused = false;
      } else if (!_musicAudible) {
        if (_musicStarted && !_musicPaused) {
          await _musicPlayer.pause();
          _musicPaused = true;
        }
      } else if (!_musicStarted) {
        await _musicPlayer.setReleaseMode(ReleaseMode.loop);
        if (!_musicAudible) return;
        await _musicPlayer.play(
          AssetSource(_musicAsset),
          volume: _settings.musicVolume,
        );
        _musicStarted = true;
        _musicPaused = false;
      } else {
        await _musicPlayer.setVolume(_settings.musicVolume);
        if (_musicPaused && _musicAudible) {
          await _musicPlayer.resume();
          _musicPaused = false;
        }
      }
    } catch (_) {
      // Missing audio output must never break the game.
    }
  }

  @override
  Future<void> playPlace() => _playAction(GameSoundAction.place);

  @override
  Future<void> playClear() => _playAction(GameSoundAction.clear);

  @override
  Future<void> playCombo(int multiplier) async {
    if (!_sfxActive) return;
    await _playOnPool(AssetSource('audio/combo.wav'));
  }

  @override
  Future<void> playLose() => _playAction(GameSoundAction.lose);

  @override
  Future<void> playClick() async {
    if (!_sfxActive) return;
    await _playOnPool(AssetSource('audio/click.wav'));
  }

  @override
  Future<bool> previewAction(GameSoundAction action) {
    if (!_sfxActive) return Future.value(false);
    final path = _customPath(action);
    if (path.isNotEmpty) return previewFile(path);
    _previewRevision++;
    return _playOnPool(AssetSource(_builtinAsset(action)), preview: true);
  }

  @override
  Future<bool> previewFile(String path, {double? volume}) async {
    if (_disposed || path.isEmpty) return false;
    final revision = ++_previewRevision;
    final epoch = _sfxEpoch;
    try {
      final exists = await File(path).exists();
      if (revision != _previewRevision) return false;
      if (!exists) {
        await stopPreview();
        return false;
      }
      return await _playOnPool(
        DeviceFileSource(path),
        volume: _sfxActive && epoch == _sfxEpoch ? volume : 0,
        preview: true,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stopPreview() async {
    _previewRevision++;
    final index = _previewIndex;
    _previewIndex = null;
    if (index == null || _disposed) return;
    // Queue the stop after any slow native start and before reuse for play.
    _sfxQueues[index] = _sfxQueues[index].then((_) async {
      try {
        await _sfxPool[index].stop();
      } catch (_) {
        // The output may already have been released by the OS.
      }
      return false;
    });
    await _sfxQueues[index];
  }

  @override
  Future<void> pauseMusic() async {
    if (_disposed) return;
    _suspended = true;
    _sfxEpoch++;
    await Future.wait([_queueMusicUpdate(), _updatePlayingEffects()]);
  }

  @override
  Future<void> resumeMusic() async {
    if (_disposed) return;
    _suspended = false;
    await _queueMusicUpdate();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _musicQueue;
    await Future.wait(_sfxQueues);
    for (final player in _sfxPool) {
      try {
        await player.dispose();
      } catch (_) {
        // Ignore dispose errors from a partially initialized player.
      }
    }
    try {
      await _musicPlayer.dispose();
    } catch (_) {
      // Ignore dispose errors from a partially initialized player.
    }
  }
}
