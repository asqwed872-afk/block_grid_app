import 'dart:io';

import 'package:audioplayers/audioplayers.dart';

import '../game/settings_store.dart';
import 'game_audio.dart';

class AssetGameAudio implements GameAudio {
  static const _sfxPoolSize = 4;
  static const _musicAsset = 'audio/music.wav';

  final List<AudioPlayer> _sfxPool;
  final AudioPlayer _musicPlayer;
  AppSettings _settings = const AppSettings();
  Future<void> _settingsQueue = Future<void>.value();
  int _nextSfx = 0;
  bool _musicStarted = false;
  bool _musicPaused = false;
  bool _disposed = false;

  AssetGameAudio()
    : _sfxPool = List.generate(
        _sfxPoolSize,
        (i) => AudioPlayer(playerId: 'sfx_$i'),
      ),
      _musicPlayer = AudioPlayer(playerId: 'music');

  bool get _sfxActive => _settings.sfxEnabled && _settings.sfxVolume > 0;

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
      if (_disposed) return false;
      await player.play(source, volume: volume.clamp(0.0, 1.0).toDouble());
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
  Future<void> applySettings(AppSettings settings) {
    _settings = settings;
    if (_disposed) return Future<void>.value();
    _settingsQueue = _settingsQueue
        .then((_) => _syncMusic())
        .catchError((_) {});
    return _settingsQueue;
  }

  Future<void> _syncMusic() async {
    if (_disposed) return;
    final settings = _settings;
    try {
      if (settings.musicEnabled) {
        if (!_musicStarted) {
          await _musicPlayer.setReleaseMode(ReleaseMode.loop);
          await _musicPlayer.play(
            AssetSource(_musicAsset),
            volume: settings.musicVolume.clamp(0.0, 1.0).toDouble(),
          );
          _musicStarted = true;
          _musicPaused = false;
        } else if (_musicPaused) {
          await _musicPlayer.setVolume(
            settings.musicVolume.clamp(0.0, 1.0).toDouble(),
          );
          await _musicPlayer.resume();
          _musicPaused = false;
        } else {
          await _musicPlayer.setVolume(
            settings.musicVolume.clamp(0.0, 1.0).toDouble(),
          );
        }
      } else if (_musicStarted) {
        await _musicPlayer.stop();
        _musicStarted = false;
        _musicPaused = false;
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
    await _playOnPool(
      AssetSource('audio/combo.wav'),
      _settings.sfxVolume,
    );
  }

  @override
  Future<void> playLose() => _playAction(GameSoundAction.lose);

  @override
  Future<void> playClick() async {
    if (!_sfxActive) return;
    await _playOnPool(AssetSource('audio/click.wav'), _settings.sfxVolume);
  }

  double get _previewVolume {
    final v = _settings.sfxVolume;
    return v > 0 ? v : 0.5;
  }

  @override
  Future<bool> previewAction(GameSoundAction action) async {
    if (_disposed) return false;
    final volume = _previewVolume;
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
        volume ?? _previewVolume,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> pauseMusic() async {
    if (_disposed || !_musicStarted || _musicPaused) return;
    try {
      await _musicPlayer.pause();
      _musicPaused = true;
    } catch (_) {
      // Ignore platform audio errors.
    }
  }

  @override
  Future<void> resumeMusic() async {
    if (_disposed || !_settings.musicEnabled) return;
    if (!_musicStarted) {
      await applySettings(_settings);
      return;
    }
    if (!_musicPaused) return;
    try {
      await _musicPlayer.resume();
      _musicPaused = false;
    } catch (_) {
      // Ignore platform audio errors.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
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
