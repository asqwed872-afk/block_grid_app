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
  final AudioPlayer _musicPlayer;
  AppSettings _settings = const AppSettings();
  Future<void> _musicQueue = Future<void>.value();
  int _nextSfx = 0;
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

  Future<bool> _playOnPool(Source source, double volume) async {
    if (_disposed) return false;
    final player = _sfxPool[_nextSfx % _sfxPool.length];
    _nextSfx++;
    try {
      await player.stop();
      if (_disposed || (volume > 0 && !_sfxActive)) return false;
      await player.play(
        source,
        volume: volume.clamp(0.0, 1.0).toDouble(),
        ctx: _sfxContext,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _playBuiltin(GameSoundAction action, double volume) {
    return _playOnPool(AssetSource(_builtinAsset(action)), volume);
  }

  Future<void> _playAction(GameSoundAction action) async {
    if (!_sfxActive) return;
    final volume = _settings.sfxVolume;
    final custom = _customPath(action);
    if (custom.isNotEmpty) {
      try {
        if (await File(custom).exists()) {
          final ok = await _playOnPool(DeviceFileSource(custom), volume);
          if (ok) return;
        }
      } catch (_) {
        // Fall through to the built-in sound.
      }
    }
    await _playBuiltin(action, volume);
  }

  @override
  Future<void> applySettings(AppSettings settings) async {
    if (_disposed) return;
    final wasAudible = _sfxActive;
    final previous = _settings;
    _settings = settings;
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

  Future<void> _syncMusic() async {
    if (_disposed) return;
    try {
      if (!_settings.musicEnabled) {
        if (_musicStarted) await _musicPlayer.stop();
        _musicStarted = false;
        _musicPaused = false;
      } else if (_suspended) {
        if (_musicStarted && !_musicPaused) {
          await _musicPlayer.pause();
          _musicPaused = true;
        }
      } else if (!_musicStarted) {
        await _musicPlayer.setReleaseMode(ReleaseMode.loop);
        if (_disposed || _suspended || !_settings.musicEnabled) return;
        await _musicPlayer.play(
          AssetSource(_musicAsset),
          volume: _settings.musicVolume,
        );
        _musicStarted = true;
        _musicPaused = false;
      } else {
        await _musicPlayer.setVolume(_settings.musicVolume);
        if (_musicPaused &&
            !_suspended &&
            !_disposed &&
            _settings.musicEnabled) {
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
    await _playOnPool(AssetSource('audio/combo.wav'), _settings.sfxVolume);
  }

  @override
  Future<void> playLose() => _playAction(GameSoundAction.lose);

  @override
  Future<void> playClick() async {
    if (!_sfxActive) return;
    await _playOnPool(AssetSource('audio/click.wav'), _settings.sfxVolume);
  }

  @override
  Future<bool> previewAction(GameSoundAction action) async {
    if (!_sfxActive) return false;
    final volume = _settings.sfxVolume;
    final custom = _customPath(action);
    if (custom.isNotEmpty) {
      try {
        if (await File(custom).exists()) {
          final ok = await _playOnPool(DeviceFileSource(custom), volume);
          if (ok) return true;
        }
      } catch (_) {
        // Fall through to built-in fallback.
      }
      await _playBuiltin(action, volume);
      return false;
    }
    return _playBuiltin(action, volume);
  }

  @override
  Future<bool> previewFile(String path, {double? volume}) async {
    if (_disposed || path.isEmpty) return false;
    try {
      if (!await File(path).exists()) return false;
      return await _playOnPool(
        DeviceFileSource(path),
        _sfxActive ? volume ?? _settings.sfxVolume : 0,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> pauseMusic() async {
    if (_disposed) return;
    _suspended = true;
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
