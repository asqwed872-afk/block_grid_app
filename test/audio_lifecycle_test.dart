import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:block_grid_app/audio/audioplayers_game_audio.dart';
import 'package:block_grid_app/audio/game_audio.dart';
import 'package:block_grid_app/game/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _Player extends Fake implements AudioPlayer {
  @override
  PlayerState state = PlayerState.stopped;
  @override
  double volume = 1;
  final List<String> assets = [];
  final started = Completer<void>();
  Completer<void>? loading;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {
    expect(releaseMode, ReleaseMode.loop);
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    if (!started.isCompleted) started.complete();
    if (loading != null) await loading!.future;
    assets.add(
      source is DeviceFileSource ? source.path : (source as AssetSource).path,
    );
    this.volume = volume ?? this.volume;
    state = PlayerState.playing;
  }

  @override
  Future<void> setVolume(double volume) async => this.volume = volume;

  @override
  Future<void> pause() async => state = PlayerState.paused;

  @override
  Future<void> resume() async => state = PlayerState.playing;

  @override
  Future<void> stop() async => state = PlayerState.stopped;

  @override
  Future<void> dispose() async => state = PlayerState.disposed;
}

void main() {
  late Map<String, _Player> players;
  late AssetGameAudio audio;
  late _Player music;

  setUp(() {
    players = {};
    audio = AssetGameAudio(createPlayer: (id) => players[id] = _Player());
    music = players['music']!;
  });
  tearDown(() => audio.dispose());

  test(
    'a missing file stops the previous preview but falls back during play',
    () async {
      await audio.applySettings(
        const AppSettings(customPlaceSoundPath: 'missing/place_404.wav'),
      );
      await audio.previewAction(GameSoundAction.clear);
      expect(await audio.previewAction(GameSoundAction.place), isFalse);
      expect(players['sfx_0']!.state, PlayerState.stopped);
      expect(players.values.expand((p) => p.assets), ['audio/clear.wav']);
      await audio.playPlace();
      expect(players['sfx_1']!.assets, ['audio/place.wav']);
    },
  );

  test(
    'previews replace each other and stop independently of gameplay and music',
    () async {
      await audio.applySettings(const AppSettings(musicEnabled: true));
      await audio.playPlace();
      await audio.previewAction(GameSoundAction.clear);
      await audio.previewAction(GameSoundAction.lose);
      final preview = players['sfx_1']!;
      expect(preview.assets, ['audio/clear.wav', 'audio/lose.wav']);
      await audio.stopPreview();
      expect(preview.state, PlayerState.stopped);
      expect(players['sfx_0']!.state, PlayerState.playing);
      expect(music.state, PlayerState.playing);
    },
  );

  test(
    'leaving settings also stops an effect that is still starting',
    () async {
      final player = players['sfx_0']!..loading = Completer<void>();
      final pending = audio.previewAction(GameSoundAction.clear);
      await player.started.future;
      final second = audio.previewAction(GameSoundAction.place);
      final stop = audio.stopPreview();
      player.loading!.complete();
      await pending;
      expect(await second, isFalse);
      await stop;
      expect(player.state, PlayerState.stopped);
      expect(player.assets, ['audio/clear.wav']);
    },
  );

  for (final pause in [true, false]) {
    test(
      'a valid import survives ${pause ? "backgrounding" : "muting"} during startup',
      () async {
        final player = players['sfx_0']!..loading = Completer<void>();
        const path = 'assets/audio/place.wav';
        final validating = audio.previewFile(path);
        await player.started.future;
        if (pause) {
          await audio.pauseMusic();
          await audio.resumeMusic();
        } else {
          await audio.applySettings(const AppSettings(sfxVolume: 0));
        }
        player.loading!.complete();
        expect(await validating, isTrue);
        expect(player.state, PlayerState.stopped);
        expect(player.assets, [path]);
      },
    );
  }

  test('silent validation stops the imported file immediately', () async {
    await audio.applySettings(const AppSettings(sfxEnabled: false));
    const path = 'assets/audio/place.wav';
    expect(await audio.previewFile(path), isTrue);
    final player = players['sfx_0']!;
    expect(player.assets, [path]);
    expect(player.volume, 0);
    expect(player.state, PlayerState.stopped);
  });

  test(
    'zero music volume skips startup and pauses an active loop until audible',
    () async {
      const silent = AppSettings(musicEnabled: true, musicVolume: 0);
      final audible = silent.copyWith(musicVolume: 0.4);
      await audio.applySettings(silent);
      expect(music.assets, isEmpty);
      await audio.applySettings(audible);
      expect(music.state, PlayerState.playing);
      await audio.applySettings(silent);
      expect(music.state, PlayerState.paused);
      await audio.pauseMusic();
      await audio.applySettings(audible);
      expect(music.state, PlayerState.paused);
      await audio.resumeMusic();
      expect(music.state, PlayerState.playing);
      expect(music.volume, 0.4);
      expect(music.assets, hasLength(1));
    },
  );

  test(
    'an effect still loading when the app pauses cannot resume by itself',
    () async {
      final effect = players['sfx_0']!..loading = Completer<void>();
      final start = audio.playPlace();
      await effect.started.future;
      await audio.pauseMusic();
      await audio.resumeMusic();
      effect.loading!.complete();
      await start;
      expect(effect.state, PlayerState.stopped);
    },
  );

  test(
    'mute and volume changes reach effects that are still loading',
    () async {
      final effect = players['sfx_0']!..loading = Completer<void>();
      final start = audio.playClear();
      await effect.started.future;
      await audio.applySettings(const AppSettings(sfxVolume: 0.1));
      effect.loading!.complete();
      await start;
      expect(effect.volume, 0.1);
      final second = players['sfx_1']!..loading = Completer<void>();
      final click = audio.playClick();
      await second.started.future;
      await audio.applySettings(const AppSettings(sfxEnabled: false));
      second.loading!.complete();
      await click;
      expect(second.state, PlayerState.stopped);
      expect(effect.state, PlayerState.stopped);
    },
  );

  test('reusing a busy player leaves the newest effect playing', () async {
    final effect = players['sfx_0']!..loading = Completer<void>();
    final start = audio.playPlace();
    await effect.started.future;
    await audio.playClear();
    await audio.playCombo(2);
    await audio.playClick();
    final last = audio.playLose();
    effect.loading!.complete();
    await Future.wait([start, last]);
    expect(effect.assets.last, 'audio/lose.wav');
    expect(effect.state, PlayerState.playing);
  });

  test(
    'a background event during playback startup wins over the start',
    () async {
      const enabled = AppSettings(musicEnabled: true);
      music.loading = Completer<void>();
      final start = audio.applySettings(enabled);
      await music.started.future;
      final pause = audio.pauseMusic();
      music.loading!.complete();
      await Future.wait([start, pause]);
      expect(music.state, PlayerState.paused);

      await audio.applySettings(enabled.copyWith(musicVolume: 0.6));
      expect(music.state, PlayerState.paused);
      await audio.resumeMusic();
      expect(music.state, PlayerState.playing);
      expect(music.assets, ['audio/music.wav']);
      expect(music.volume, 0.6);
      await audio.applySettings(enabled.copyWith(musicVolume: 0.1));
      expect(music.volume, 0.1);
      await audio.applySettings(const AppSettings());
      expect(music.state, PlayerState.stopped);
      await audio.resumeMusic();
      expect(music.state, PlayerState.stopped);
    },
  );

  test(
    'music stays silent until foreground and effects respect mute',
    () async {
      const enabled = AppSettings(musicEnabled: true);
      await audio.pauseMusic();
      await audio.applySettings(enabled);
      await audio.playPlace();
      expect(players.values.expand((p) => p.assets), isEmpty);
      await audio.resumeMusic();
      expect(music.state, PlayerState.playing);
      await audio.playPlace();
      final effect = players['sfx_0']!;
      expect(effect.assets, ['audio/place.wav']);
      await audio.applySettings(enabled.copyWith(sfxVolume: 0.2));
      expect(effect.volume, 0.2);
      await audio.applySettings(enabled.copyWith(sfxEnabled: false));
      expect(effect.state, PlayerState.stopped);
      await audio.playClick();
      await audio.applySettings(enabled.copyWith(sfxVolume: 0));
      await audio.playCombo(2);
      expect(players.values.expand((p) => p.assets), hasLength(2));
      expect(music.state, PlayerState.playing);
      await audio.dispose();
      expect(
        players.values.every((p) => p.state == PlayerState.disposed),
        isTrue,
      );
    },
  );
}
