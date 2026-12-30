import 'package:block_grid_app/game/game_config.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/models.dart';
import 'package:block_grid_app/game/piece_catalog.dart';
import 'package:block_grid_app/game/player_stats.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/game/settings_store.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:block_grid_app/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_locale_helper.dart';

class _RetryStore extends PlayerStatsStore {
  int attempts = 0;
  PlayerStats? saved;

  @override
  Future<void> save(PlayerStats stats) async {
    if (++attempts == 1) throw StateError('Storage unavailable');
    saved = stats;
  }
}

void finish(GameController game, {int streak = 1}) {
  game.tray = [
    for (final id in ['E01', 'H03', 'H03']) TrayPiece(PieceCatalog.byId(id), 0),
  ];
  game.board = List.generate(64, (i) => i % 9 == 0 ? -1 : 0);
  game.streak = streak;
  game.elapsedSeconds = 61;
  expect(game.place(0, 0, 0), isTrue);
  expect(game.gameOver, isTrue);
  expect(game.place(1, 0, 0), isFalse);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'finished games accumulate across restarts without counting abandoned runs',
    () async {
      SharedPreferences.setMockInitialValues({GameConfig.bestScoreKey: 123});
      final game = GameController(statsStore: PlayerStatsStore());
      await game.loadStats();
      expect(game.stats.games, 0);
      await game.newGame();
      await game.newGame();
      finish(game, streak: 3);
      await game.restart();
      finish(game);
      await game.saveCurrentGame();
      await game.retrySave();
      final restored = GameController(statsStore: PlayerStatsStore());
      await restored.loadStats();
      expect(restored.stats.games, 2);
      expect(restored.stats.lines, 4);
      expect(restored.stats.seconds, 122);
      expect(restored.stats.combo, 4);
      await restored.resetBest();
      expect(restored.stats.games, 2);
    },
  );

  test(
    'a failed write retries the totals without counting a game twice',
    () async {
      final store = _RetryStore();
      final game = GameController(statsStore: store);
      finish(game);
      await Future<void>.delayed(Duration.zero);
      expect(game.statsSaveFailed, isTrue);
      await Future.wait([game.retrySave(), game.retrySave()]);
      expect(game.statsSaveFailed, isFalse);
      expect(store.attempts, 2);
      expect(store.saved!.games, 1);
      expect(store.saved!.lines, 2);
    },
  );

  test('invalid statistics do not prevent loading an existing game', () async {
    SharedPreferences.setMockInitialValues({GameConfig.statsKey: '{'});
    expect((await PlayerStatsStore().load()).games, 0);
    SharedPreferences.setMockInitialValues({
      GameConfig.statsKey: '{"games":5,"combo":30,"lines":-1,"seconds":"bad"}',
    });
    final stats = await PlayerStatsStore().load();
    expect(stats.games, 5);
    expect(stats.combo, GameConfig.comboCap);
    expect(stats.lines, 0);
    expect(stats.seconds, 0);
  });

  testWidgets(
    'statistics fit a small screen and show hours and completed totals',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController()
        ..stats = const PlayerStats(
          games: 12,
          seconds: 3671,
          lines: 412,
          combo: 3,
        );
      await tester.pumpWidget(
        localizedApp(
          home: SettingsScreen(game: game, settings: AppSettingsController()),
        ),
      );
      final tile = find.text('Статистика');
      await tester.scrollUntilVisible(
        tile,
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      for (final value in ['12', '1:01:11', '412', '×3']) {
        expect(find.text(value), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'music toggle persists without touching effects or moving the field',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = AppSettingsController(
        store: SharedPrefsSettingsStore(),
        initial: const AppSettings(musicEnabled: true, musicVolume: 0.42),
      );
      final game = GameController();
      await game.newGame();
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: game, settings: settings, onMenu: () {}),
        ),
      );
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(BoardView));
      final effects = settings.settings.sfxEnabled;
      await tester.tap(find.byTooltip('Выключить музыку'));
      await tester.pumpAndSettle();
      expect((await SharedPrefsSettingsStore().load()).musicEnabled, isFalse);
      await tester.tap(find.byTooltip('Включить музыку'));
      await tester.pumpAndSettle();
      expect(settings.musicEnabled, isTrue);
      expect(settings.musicVolume, 0.42);
      expect(settings.settings.sfxEnabled, effects);
      expect(tester.getRect(find.byType(BoardView)), board);
      expect(game.piecesPlaced, 0);
      await settings.setMusicVolume(0);
      await tester.pump();
      await tester.tap(find.byTooltip('Включить музыку'));
      await tester.pumpAndSettle();
      expect(settings.musicVolume, AppSettings.defaultMusicVolume);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
