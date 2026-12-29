import 'dart:async';
import 'dart:math';

import 'package:block_grid_app/audio/game_audio.dart';
import 'package:block_grid_app/game/best_score_store.dart';
import 'package:block_grid_app/game/difficulty_adjuster.dart';
import 'package:block_grid_app/game/game_config.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/game_snapshot.dart';
import 'package:block_grid_app/game/models.dart';
import 'package:block_grid_app/game/piece_catalog.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/game/settings_store.dart';
import 'package:block_grid_app/l10n/app_localizations.dart';
import 'package:block_grid_app/main.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'drag_helper.dart';
import 'test_locale_helper.dart';

class FakeGameSnapshotStore implements GameSnapshotStore {
  GameSnapshot? stored;
  Completer<void>? blockedRead;
  Completer<void>? blockedSave;
  bool failWrites = false;
  bool failReads = false;
  int reads = 0;
  int saves = 0;
  int clears = 0;

  @override
  Future<GameSnapshot?> load() async {
    reads++;
    final position = stored;
    if (blockedRead != null) await blockedRead!.future;
    if (failReads) throw Exception('Storage unavailable');
    return position;
  }

  @override
  Future<void> save(GameSnapshot snapshot) async {
    if (blockedSave != null) await blockedSave!.future;
    if (failWrites) throw StateError('Save failed');
    stored = snapshot;
    saves++;
  }

  @override
  Future<void> clear() async {
    if (failWrites) throw StateError('Clear failed');
    stored = null;
    clears++;
  }
}

class LifecycleAudio extends NoopGameAudio {
  int pauses = 0;
  int resumes = 0;

  @override
  Future<void> pauseMusic() async => pauses++;

  @override
  Future<void> resumeMusic() async => resumes++;
}

class FakeSettingsStore implements SettingsStore {
  AppSettings stored;
  int saves = 0;
  FakeSettingsStore([this.stored = const AppSettings()]);

  @override
  Future<AppSettings> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    stored = settings;
    saves++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('new labels exist in all supported locales', () async {
    const locales = [
      Locale('ru'),
      Locale('en'),
      Locale('es'),
      Locale('pt', 'BR'),
      Locale('pt'),
      Locale('de'),
      Locale('fr'),
    ];
    for (final locale in locales) {
      final l10n = await AppLocalizations.delegate.load(locale);
      expect(l10n.resume, isNotEmpty, reason: '$locale resume');
      expect(l10n.runSummaryTitle, isNotEmpty, reason: '$locale summary');
      expect(l10n.summaryLines(2), contains('2'), reason: '$locale lines');
      expect(l10n.summaryMaxCombo(3), contains('3'), reason: '$locale combo');
      expect(
        l10n.summaryTime('1:05'),
        contains('1:05'),
        reason: '$locale time',
      );
      expect(l10n.summaryPieces(4), contains('4'), reason: '$locale pieces');
      expect(l10n.sectionDifficulty, isNotEmpty, reason: '$locale difficulty');
      expect(l10n.difficultyHint, contains('35'), reason: '$locale odds');
      expect(l10n.languagePortuguese, 'Português');
      expect(l10n.difficultyOff, isNotEmpty);
      expect(l10n.difficultyWeak, isNotEmpty);
      expect(l10n.difficultyMedium, isNotEmpty);
      expect(l10n.difficultyStrong, isNotEmpty);
    }
  });

  group('adaptive difficulty levels', () {
    test('off always returns base 50/35/15 regardless of score or form', () {
      final a = DifficultyAdjuster(level: AdaptiveDifficulty.off);
      for (var i = 0; i < 24; i++) {
        a.recordPlacement(linesCleared: 4, occupancy: 0.8);
      }
      final p = a.probabilitiesFor(100000);
      expect(p.easy, closeTo(0.50, 1e-9));
      expect(p.medium, closeTo(0.35, 1e-9));
      expect(p.hard, closeTo(0.15, 1e-9));
    });

    test('medium keeps the previous correction behavior', () {
      final p = DifficultyAdjuster(level: AdaptiveDifficulty.medium)
          .probabilitiesFor(100000);
      expect(p.easy, closeTo(0.40, 1e-9));
      expect(p.medium, closeTo(0.35, 1e-9));
      expect(p.hard, closeTo(0.25, 1e-9));
    });

    test('weak and strong scale the correction gain with the same clamp', () {
      final weak = DifficultyAdjuster(level: AdaptiveDifficulty.weak)
          .probabilitiesFor(1000);
      final medium = DifficultyAdjuster(level: AdaptiveDifficulty.medium)
          .probabilitiesFor(1000);
      final strong = DifficultyAdjuster(level: AdaptiveDifficulty.strong)
          .probabilitiesFor(1000);
      expect(weak.hard, closeTo(0.17, 1e-9)); // 15 + 2
      expect(medium.hard, closeTo(0.19, 1e-9)); // 15 + 4
      expect(strong.hard, closeTo(0.21, 1e-9)); // 15 + 6
      expect(medium.easy, closeTo(0.46, 1e-9));
      expect(weak.medium, closeTo(0.35, 1e-9));
      expect(strong.medium, closeTo(0.35, 1e-9));

      final capped = DifficultyAdjuster(level: AdaptiveDifficulty.strong)
          .probabilitiesFor(100000);
      expect(capped.hard, closeTo(0.30, 1e-9)); // 15 + 10*1.5
      expect(capped.easy, closeTo(0.35, 1e-9));
    });
  });

  group('game save / resume', () {
    testWidgets('a slow read releases the splash before the menu is ready', (
      tester,
    ) async {
      final read = Completer<void>();
      final store = FakeGameSnapshotStore()..blockedRead = read;
      tester.binding.resetFirstFrameSent();
      await tester.pumpWidget(
        GameStartup(
          app: BlockGridApp(
            controller: GameController(gameStore: store),
            settings: AppSettingsController(),
          ),
        ),
      );
      expect(tester.binding.sendFramesToEngine, isFalse);
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.binding.sendFramesToEngine, isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(AppRoot), findsNothing);
      read.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppRoot), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
      'a startup read failure allows retry without overwriting the game',
      (tester) async {
        final store = FakeGameSnapshotStore();
        final previous = GameController(gameStore: store);
        await previous.newGame();
        previous.score = 173;
        await previous.saveCurrentGame();
        final oldGame = store.stored;
        store.failReads = true;
        final game = GameController(gameStore: store);
        tester.binding.resetFirstFrameSent();
        await tester.pumpWidget(
          GameStartup(
            app: BlockGridApp(
              controller: game,
              settings: AppSettingsController(
                initial: const AppSettings(
                  localeCode: 'ru',
                  themeCode: 'light',
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.binding.sendFramesToEngine, isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Играть'), findsNothing);
        final scaffold = find.byType(Scaffold);
        final colors = Theme.of(tester.element(scaffold)).colorScheme;
        expect(colors.brightness, Brightness.light);
        expect(
          tester.widget<Scaffold>(scaffold).backgroundColor,
          colors.surface,
        );
        expect(find.text('Повторить'), findsOneWidget);
        expect(store.stored, same(oldGame));
        await tester.tap(find.text('Повторить'));
        await tester.pumpAndSettle();
        expect(find.text('Повторить'), findsOneWidget);
        store.failReads = false;
        final read = store.blockedRead = Completer<void>();
        await tester.tap(find.text('Повторить'));
        await tester.tap(find.text('Повторить'));
        await tester.pump();
        expect(store.reads, 3, reason: 'Two failures and a single retry');
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        read.complete();
        await tester.pumpAndSettle();
        expect(find.text('Продолжить'), findsOneWidget);
        expect(find.text('Счёт: 173'), findsOneWidget);
        expect(store.stored, same(oldGame));
        await tester.tap(find.text('Продолжить'));
        await tester.pumpAndSettle();
        expect(game.score, 173);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    test(
      'only beating a record counts and old saves do not invent one',
      () async {
        final store = FakeGameSnapshotStore();
        final game = GameController(gameStore: store)..best = 1;
        await game.newGame();
        game.tray = [
          for (var i = 0; i < 3; i++) TrayPiece(PieceCatalog.byId('E01'), i),
        ];
        game.place(0, 0, 0);
        expect(game.isNewRecord, isFalse);
        game.place(1, 0, 1);
        expect(game.isNewRecord, isTrue);
        await game.saveCurrentGame();
        final json = store.stored!.toJson();
        store.stored = GameSnapshot.fromJson(json);
        final restored = GameController(gameStore: store)..best = 2;
        expect(await restored.loadSavedGame(), isTrue);
        expect(restored.isNewRecord, isTrue);
        store.stored = GameSnapshot.fromJson(json..remove('beatBest'));
        expect(await restored.loadSavedGame(), isTrue);
        expect(restored.isNewRecord, isFalse);
        await game.restart();
        expect(game.isNewRecord, isFalse);
      },
    );

    test('a saved record repairs a stale best but respects resets and newer scores', () async {
      final positions = FakeGameSnapshotStore();
      final game = GameController(gameStore: positions)..best = 12;
      await game.newGame();
      game.score = 12;
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 1);
      expect(game.place(0, 0, 0), isTrue);
      await game.saveCurrentGame();
      expect(positions.stored!.beatBest, isTrue);
      final records = SharedPrefsBestScoreStore();

      Future<GameController> resume(int? best, int expected) async {
        SharedPreferences.setMockInitialValues({
          GameConfig.bestScoreKey: ?best,
        });
        final restored = GameController(store: records, gameStore: positions);
        await restored.loadBest();
        expect(await restored.loadSavedGame(), isTrue);
        expect(restored.best, expected);
        expect(restored.score, 13);
        await restored.retrySave();
        expect(await records.load(), expected);
        return restored;
      }

      expect((await resume(12, 13)).isNewRecord, isTrue);
      expect((await resume(null, 0)).isNewRecord, isFalse);
      expect((await resume(20, 20)).isNewRecord, isFalse);
      positions.stored = GameSnapshot.fromJson(
        positions.stored!.toJson()..remove('beatBest'),
      );
      expect((await resume(12, 12)).isNewRecord, isFalse);
    });

    test('a delayed read cannot undo a fresh move', () async {
      final store = FakeGameSnapshotStore()..blockedRead = Completer<void>();
      final game = GameController(gameStore: store);
      await game.newGame();
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 1);
      await game.saveCurrentGame();
      final loading = game.loadSavedGame();
      await Future<void>.delayed(Duration.zero);
      expect(store.reads, 1);
      expect(game.place(0, 0, 1), isTrue);
      store.blockedRead!.complete();
      expect(await loading, isFalse);
      expect(game.piecesPlaced, 1);
      expect(game.board[1], 1);
      expect(game.tray.first, isNull);
    });

    test('a valid move alone persists the latest playable position', () async {
      final store = FakeGameSnapshotStore();
      final game = GameController(gameStore: store, rng: Random(5));
      expect(game.adjuster.level, AdaptiveDifficulty.off);
      await game.newGame();
      game.tray = [
        for (var i = 0; i < 3; i++) TrayPiece(PieceCatalog.byId('E01'), i),
      ];
      game.board.fillRange(1, 8, 3);
      game.streak = 1;
      expect(game.place(0, 0, 1), isFalse);
      expect(game.place(0, 0, 0), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(store.saves, 1);
      final restored = GameController(gameStore: store);
      expect(await restored.loadSavedGame(), isTrue);
      expect(restored.board, game.board);
      expect(restored.tray.first, isNull);
      expect(restored.tray.last!.colorIndex, 2);
      expect(restored.score, 21);
      expect(restored.streak, 2);
      expect(restored.linesCleared, 1);
      expect(restored.maxCombo, 2);
      expect(restored.adjuster.windowPlacements, 1);
      expect(restored.adjuster.windowLines, 1);
    });

    test(
      'rapid moves share the latest queued save behind slow storage',
      () async {
        final store = FakeGameSnapshotStore();
        final game = GameController(gameStore: store);
        await game.newGame();
        store.blockedSave = Completer<void>();
        final first = game.saveCurrentGame();
        await Future<void>.delayed(Duration.zero);
        game.tray = [
          for (var i = 0; i < 3; i++) TrayPiece(PieceCatalog.byId('E01'), i),
        ];
        expect(game.place(0, 0, 0), isTrue);
        final waiting = game.saveCurrentGame();
        expect(game.place(1, 1, 1), isTrue);
        expect(game.place(2, 2, 2), isTrue);
        game.tickSecond();
        final pause = game.saveCurrentGame();
        store.blockedSave!.complete();
        await Future.wait([first, waiting, pause]);
        expect(store.saves, 2);
        expect(store.stored?.piecesPlaced, 3);
        expect(store.stored?.elapsedSeconds, 1);
        expect(store.stored?.board, game.board);
        expect(game.hasSavedGame, isTrue);
      },
    );

    test(
      'a queued restart clears the old run even if a new save fails',
      () async {
        final store = FakeGameSnapshotStore();
        final game = GameController(gameStore: store);
        await game.newGame();
        game.score = 99;
        await game.saveCurrentGame();
        final queued = game.saveCurrentGame();
        final restarted = game.newGame();
        final failing = Completer<void>();
        store.blockedSave = failing;
        final saving = game.saveCurrentGame();
        await restarted;
        expect(store.stored, isNull);
        failing.completeError(StateError('Out of space'));
        await Future.wait([queued, saving]);
        expect(store.stored, isNull);
        expect(game.saveFailed, isTrue);
        store.blockedSave = null;
        await game.retrySave();
        expect(store.stored?.score, 0);
      },
    );

    test(
      'a delayed write cannot resurrect the previous run on restart',
      () async {
        final store = FakeGameSnapshotStore();
        final game = GameController(gameStore: store);
        await game.newGame();
        store.blockedSave = Completer<void>();
        game.score = 123;
        final oldWrite = game.saveCurrentGame();
        await Future<void>.delayed(Duration.zero);
        final restarted = game.newGame();
        expect(game.score, 0);
        expect(game.hasSavedGame, isFalse);
        store.blockedSave!.complete();
        await Future.wait([oldWrite, restarted]);
        expect(store.stored, isNull);
        expect(await GameController(gameStore: store).loadSavedGame(), isFalse);
      },
    );

    test(
      'resume restores settings and legacy keys after a cold start',
      () async {
        SharedPreferences.setMockInitialValues({
          GameConfig.bestScoreKey: 900,
          GameConfig.settingsLocaleKey: 'ru',
          GameConfig.settingsAdaptiveDifficultyKey: 'medium',
        });
        final settings = AppSettingsController(
          store: SharedPrefsSettingsStore(),
        );
        await settings.load();
        expect(settings.locale, const Locale('ru'));
        expect(settings.adaptiveDifficulty, 'medium');
        final game = GameController(gameStore: SharedPrefsGameSnapshotStore());
        await game.newGame();
        game.score = 456;
        await game.saveCurrentGame();
        await Future.wait([
          settings.setSfxVolume(0.2),
          settings.setSfxVolume(0.7),
          settings.setLocaleCode('pt'),
          settings.setMusicEnabled(true),
          settings.setAdaptiveDifficulty('weak'),
        ]);
        final restored = GameController(
          store: SharedPrefsBestScoreStore(),
          gameStore: SharedPrefsGameSnapshotStore(),
        );
        final loaded = AppSettingsController(store: SharedPrefsSettingsStore());
        await loaded.load();
        await restored.loadBest();
        expect(await restored.loadSavedGame(), isTrue);
        expect(restored.score, 456);
        expect(restored.best, 900);
        expect(loaded.locale, const Locale('pt'));
        expect(loaded.sfxVolume, 0.7);
        expect(loaded.musicEnabled, isTrue);
        expect(loaded.adaptiveDifficulty, 'weak');
        await restored.newGame();
        expect(await SharedPrefsGameSnapshotStore().load(), isNull);
        expect(await SharedPrefsSettingsStore().load(), loaded.settings);
        expect(await SharedPrefsBestScoreStore().load(), 900);
      },
    );

    test(
      'saves and restores board, tray, score, streak, index and adjuster',
      () async {
        final store = FakeGameSnapshotStore();
        final c = GameController(gameStore: store, rng: Random(1));
        await c.newGame();
        c.board[0] = 2;
        c.board[63] = 5;
        c.tray = <TrayPiece?>[
          TrayPiece(PieceCatalog.byId('E02'), 3),
          null,
          TrayPiece(PieceCatalog.byId('H01'), 1),
        ];
        c.score = 123;
        c.streak = 4;
        c.dealtHandIndex = 7;
        c.elapsedSeconds = 99;
        c.linesCleared = 12;
        c.maxCombo = 5;
        c.piecesPlaced = 20;
        // Hot form from a complete window, then partial next window.
        for (var i = 0; i < 12; i++) {
          c.adjuster.recordPlacement(linesCleared: 4, occupancy: 0.3);
        }
        for (var i = 0; i < 11; i++) {
          c.adjuster.recordPlacement(linesCleared: 0, occupancy: 0.3);
        }
        expect(c.adjuster.formShift, 10);
        expect(c.adjuster.windowPlacements, 11);

        await c.saveCurrentGame();
        expect(c.hasSavedGame, isTrue);
        expect(store.stored, isNotNull);

        final restored = GameController(gameStore: store, rng: Random(2))
          ..setDifficultyLevel(AdaptiveDifficulty.strong);
        expect(await restored.loadSavedGame(), isTrue);
        expect(restored.board[0], 2);
        expect(restored.board[63], 5);
        expect(restored.tray[0]!.def.id, 'E02');
        expect(restored.tray[0]!.colorIndex, 3);
        expect(restored.tray[1], isNull);
        expect(restored.tray[2]!.def.id, 'H01');
        expect(restored.score, 123);
        expect(restored.streak, 4);
        expect(restored.dealtHandIndex, 7);
        expect(restored.elapsedSeconds, 99);
        expect(restored.linesCleared, 12);
        expect(restored.maxCombo, 5);
        expect(restored.piecesPlaced, 20);
        expect(restored.adjuster.formShift, 10);
        expect(restored.adjuster.struggle, isFalse);
        expect(restored.adjuster.windowPlacements, 11);
        expect(restored.adjuster.windowLines, 0);
        expect(restored.adjuster.level, AdaptiveDifficulty.strong);
        expect(restored.hasSavedGame, isTrue);
        expect(restored.hasActiveRun, isTrue);
      },
    );

    test('starting a new game clears the saved run and resets state', () async {
      final store = FakeGameSnapshotStore();
      final c = GameController(gameStore: store, rng: Random(1));
      await c.newGame();
      c.score = 77;
      c.board[1] = 3;
      await c.saveCurrentGame();
      expect(store.stored, isNotNull);

      await c.newGame();
      expect(store.stored, isNull);
      expect(c.score, 0);
      expect(c.streak, 0);
      expect(c.dealtHandIndex, 1);
      expect(c.board.every((v) => v == -1), isTrue);
      expect(c.gameOver, isFalse);

      final fresh = GameController(gameStore: store, rng: Random(2));
      expect(await fresh.loadSavedGame(), isFalse);
    });

    test('restores after full controller recreation with fake store', () async {
      final store = FakeGameSnapshotStore();
      final first = GameController(gameStore: store, rng: Random(3));
      await first.newGame();
      first.score = 456;
      first.streak = 2;
      first.dealtHandIndex = 3;
      await first.saveCurrentGame();

      final second = GameController(gameStore: store, rng: Random(4));
      expect(await second.loadSavedGame(), isTrue);
      expect(second.score, 456);
      expect(second.streak, 2);
      expect(second.dealtHandIndex, 3);
      expect(second.tray.whereType<TrayPiece>().length, 3);
    });

    test('SharedPreferences snapshot store round-trips and clears', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPrefsGameSnapshotStore();
      final snapshot = GameSnapshot(
        board: List<int>.generate(64, (i) => i == 0 ? 1 : -1),
        tray: [
          const SavedTrayPiece('E01', 2),
          null,
          const SavedTrayPiece('M01', 0),
        ],
        score: 42,
        streak: 1,
        dealtHandIndex: 2,
        formShift: -10,
        struggle: true,
        windowPlacements: 5,
        windowLines: 2,
        elapsedSeconds: 65,
        linesCleared: 3,
        maxCombo: 2,
        piecesPlaced: 8,
      );
      await store.save(snapshot);
      final loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.board, snapshot.board);
      expect(loaded.tray[0]?.defId, 'E01');
      expect(loaded.tray[1], isNull);
      expect(loaded.tray[2]?.colorIndex, 0);
      expect(loaded.score, 42);
      expect(loaded.formShift, -10);
      expect(loaded.struggle, isTrue);
      expect(loaded.windowPlacements, 5);
      expect(loaded.windowLines, 2);
      expect(loaded.elapsedSeconds, 65);
      expect(loaded.linesCleared, 3);
      expect(loaded.maxCombo, 2);
      expect(loaded.piecesPlaced, 8);

      await store.clear();
      expect(await store.load(), isNull);
    });

    test(
      'wrong preference types do not prevent loading unaffected data',
      () async {
        SharedPreferences.setMockInitialValues({
          GameConfig.settingsHapticsKey: 'yes',
          GameConfig.settingsMusicVolumeKey: false,
          GameConfig.settingsThemeKey: 123,
          GameConfig.settingsLocaleKey: 'de',
          GameConfig.settingsSfxEnabledKey: false,
          GameConfig.bestScoreKey: 'oops',
          GameConfig.savedGameKey: 12,
        });
        final settings = await SharedPrefsSettingsStore().load();
        expect(settings.hapticsEnabled, isTrue);
        expect(settings.musicVolume, AppSettings.defaultMusicVolume);
        expect(settings.themeCode, 'dark');
        expect(settings.localeCode, 'de');
        expect(settings.sfxEnabled, isFalse);
        expect(await SharedPrefsBestScoreStore().load(), 0);
        expect(await SharedPrefsGameSnapshotStore().load(), isNull);
      },
    );

    test(
      'an unknown shape leaves the stored position intact until a new game',
      () async {
        final store = FakeGameSnapshotStore();
        final game = GameController(gameStore: store);
        await game.newGame();
        game.board[0] = 4;
        await game.saveCurrentGame();
        final json = store.stored!.toJson();
        json['tray'] = [
          null,
          {'id': 'E01', 'color': 1},
          {'id': 'unknown', 'color': 2},
        ];
        final original = store.stored = GameSnapshot.fromJson(json);
        final restored = GameController(gameStore: store);
        expect(await restored.loadSavedGame(), isFalse);
        expect(restored.canContinue, isFalse);
        expect(restored.board.first, -1);
        await restored.saveCurrentGame();
        expect(store.stored, same(original));
        await restored.newGame();
        expect(store.stored, isNull);
      },
    );

    test('a recognized position with no moves left is still cleared', () async {
      final store = FakeGameSnapshotStore();
      final game = GameController(gameStore: store);
      await game.newGame();
      game.board = List.generate(64, (index) => index % 9 == 0 ? -1 : 1);
      game.tray = [null, null, TrayPiece(PieceCatalog.byId('H03'), 1)];
      await game.saveCurrentGame();
      final restored = GameController(gameStore: store);
      expect(await restored.loadSavedGame(), isFalse);
      expect(restored.canContinue, isFalse);
      expect(store.stored, isNull);
    });

    test('corrupt saved json is ignored', () async {
      SharedPreferences.setMockInitialValues({
        GameConfig.savedGameKey: '{bad json',
      });
      expect(await SharedPrefsGameSnapshotStore().load(), isNull);
    });

    test('placement updates run stats and restart resets them', () async {
      final c = GameController(rng: Random(1));
      await c.newGame();
      final e01 = PieceCatalog.byId('E01');
      c.tray = <TrayPiece?>[
        TrayPiece(e01, 0),
        TrayPiece(e01, 1),
        TrayPiece(e01, 2),
      ];
      for (var col = 1; col < 8; col++) {
        c.board[3 * 8 + col] = 1;
      }
      c.tickSecond();
      expect(c.elapsedSeconds, 1);
      expect(c.place(0, 3, 0), isTrue);
      expect(c.piecesPlaced, 1);
      expect(c.linesCleared, 1);
      expect(c.maxCombo, 1);
      expect(c.lastLines, 1);
      c.restart();
      expect(c.elapsedSeconds, 0);
      expect(c.piecesPlaced, 0);
      expect(c.linesCleared, 0);
      expect(c.maxCombo, 0);
    });
  });

  testWidgets(
    'active fractions survive short pauses and the clock stops on dispose',
    (tester) async {
      final c = GameController(
        rng: Random(1),
        runClock: tester.binding.clock.stopwatch(),
      );
      await c.newGame();
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: c, settings: AppSettingsController()),
          locale: const Locale('ru'),
        ),
      );
      final lifecycle = tester.binding.handleAppLifecycleStateChanged;
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 550));
        lifecycle(AppLifecycleState.inactive);
        await tester.pump(const Duration(seconds: 15));
        lifecycle(AppLifecycleState.resumed);
      }
      expect(c.elapsedSeconds, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      expect(c.elapsedSeconds, 2);
    },
  );

  testWidgets('pausing the app saves active run and settings', (tester) async {
    final snapshotStore = FakeGameSnapshotStore();
    final settingsStore = FakeSettingsStore();
    final settings = AppSettingsController(store: settingsStore);
    await settings.load();
    final c = GameController(gameStore: snapshotStore, rng: Random(1));
    await c.newGame();
    c.score = 64;
    c.board[0] = 2;
    await tester.pumpWidget(BlockGridApp(controller: c, settings: settings));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(snapshotStore.stored?.score, 64);
    expect(snapshotStore.stored?.board[0], 2);
    expect(settingsStore.saves, greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  });

  group('run summary and menu flow', () {
    testWidgets('a record is highlighted on the summary with motion disabled', (
      tester,
    ) async {
      final game = GameController(rng: Random(5));
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
      game.place(0, 0, 0);
      game.gameOver = true;
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: game,
            settings: AppSettingsController(
              initial: const AppSettings(animationsEnabled: false),
            ),
          ),
          locale: const Locale('ru'),
        ),
      );
      expect(find.text('Новый рекорд!'), findsOneWidget);
      expect(find.text('Счёт: 1'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Новый рекорд!'),
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Играть снова'));
      await tester.pumpAndSettle();
      expect(find.text('Новый рекорд!'), findsNothing);
      expect(game.best, 1);
    });

    testWidgets('background and menu pause the clock and Android Back saves', (
      tester,
    ) async {
      final store = FakeGameSnapshotStore();
      final game = GameController(
        gameStore: store,
        runClock: tester.binding.clock.stopwatch(),
      );
      final audio = LifecycleAudio();
      final settings = AppSettingsController(
        initial: const AppSettings(localeCode: 'ru', musicEnabled: true),
      );
      final changeState = tester.binding.handleAppLifecycleStateChanged;
      changeState(AppLifecycleState.resumed);
      addTearDown(() => changeState(AppLifecycleState.resumed));
      await tester.pumpWidget(
        BlockGridApp(controller: game, settings: settings, audio: audio),
      );
      await tester.tap(find.text('Играть'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(game.elapsedSeconds, 3);
      changeState(AppLifecycleState.inactive);
      changeState(AppLifecycleState.hidden);
      changeState(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 2));
      expect(game.elapsedSeconds, 3);
      expect(store.saves, 1);
      expect(store.stored?.elapsedSeconds, 3);
      expect(audio.pauses, 1);
      changeState(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 2));
      expect(audio.resumes, 1);
      expect(game.elapsedSeconds, 5);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Продолжить'), findsOneWidget);
      expect(store.stored?.elapsedSeconds, 5);
      await tester.pump(const Duration(seconds: 20));
      expect(game.elapsedSeconds, 5);
      await tester.tap(find.text('Продолжить'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(game.elapsedSeconds, 6);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    for (final systemBack in [false, true]) {
      testWidgets(
        '${systemBack ? "Android Back" : "Menu"} cancels a held piece before the next frame',
        (tester) async {
          final store = FakeGameSnapshotStore();
          final game = GameController(gameStore: store);
          await game.newGame();
          game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
          await tester.pumpWidget(
            localizedApp(
              home: AppRoot(
                controller: game,
                settings: AppSettingsController(),
              ),
            ),
          );
          await tester.tap(find.text('Продолжить'));
          await tester.pumpAndSettle();
          final rect = tester.getRect(find.byType(BoardView));
          final cell = rect.width / 8;
          final drag = await tester.startGesture(
            tester.getCenter(find.byType(PieceCells).first),
          );
          await drag.moveTo(
            rect.topLeft + Offset(1.5 * cell, 2 * cell + dragLift(tester)),
          );
          await tester.pump();
          expect(
            tester.widget<BoardView>(find.byType(BoardView)).preview?.valid,
            isTrue,
          );
          if (systemBack) {
            await tester.binding.handlePopRoute();
          } else {
            await tester.tap(find.text('В меню'));
          }
          // Android can dispatch both releases before Flutter draws the menu.
          await drag.up();
          await tester.pumpAndSettle();
          expect(find.text('Продолжить'), findsOneWidget);
          expect(game.piecesPlaced, 0);
          expect(store.stored?.piecesPlaced, 0);
          expect(store.stored?.tray.first?.defId, 'E01');
        },
      );
    }

    testWidgets('a losing move replaces the board and removes Continue', (
      tester,
    ) async {
      final store = FakeGameSnapshotStore();
      final game = GameController(gameStore: store);
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.tap(find.text('Играть'));
      await tester.pump();
      game.tray = [
        TrayPiece(PieceCatalog.byId('E01'), 0),
        TrayPiece(PieceCatalog.byId('H03'), 1),
        null,
      ];
      game.board = List.generate(64, (i) => i % 9 == 0 ? -1 : 2);
      await game.saveCurrentGame();
      expect(store.stored, isNotNull);
      expect(game.place(0, 0, 0), isTrue);
      await tester.pumpAndSettle();
      expect(game.gameOver, isTrue);
      expect(find.byType(BoardView), findsNothing);
      expect(find.text('Заново'), findsNothing);
      expect(find.text('Итоги забега'), findsOneWidget);
      expect(find.text('Счёт: 31'), findsOneWidget);
      expect(find.text('Очищено линий: 2'), findsOneWidget);
      expect(store.stored, isNull);
      final finalBoard = List.of(game.board);
      await tester.tap(find.text('Посмотреть поле'));
      await tester.pumpAndSettle();
      expect(
        find.text('На поле нет места ни для одной из оставшихся фигур.'),
        findsOneWidget,
      );
      final view = tester.widget<BoardView>(find.byType(BoardView));
      expect(view.board, finalBoard);
      expect(view.preview, isNull);
      expect(tester.widget<PieceCells>(find.byType(PieceCells)).def.id, 'H03');
      await tester.drag(find.byType(PieceCells), const Offset(0, -160));
      await tester.pumpAndSettle();
      expect(game.board, finalBoard);
      expect(game.score, 31);
      expect(game.gameOver, isTrue);
      expect(store.stored, isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Итоги забега'), findsOneWidget);
      expect(find.byType(BoardView), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Играть'), findsOneWidget);
      expect(find.text('Продолжить'), findsNothing);
      expect(await GameController(gameStore: store).loadSavedGame(), isFalse);
    });

    testWidgets('summary shows score, lines, max combo, time and pieces', (
      tester,
    ) async {
      final c = GameController(rng: Random(1))
        ..score = 321
        ..best = 500
        ..linesCleared = 7
        ..maxCombo = 4
        ..elapsedSeconds = 125
        ..piecesPlaced = 9
        ..gameOver = true;
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: c,
            settings: AppSettingsController(),
            onMenu: () {},
          ),
          locale: const Locale('ru'),
        ),
      );
      await tester.pump();
      expect(find.text('Итоги забега'), findsOneWidget);
      expect(find.text('Игра окончена'), findsOneWidget);
      expect(find.text('Счёт: 321'), findsOneWidget);
      expect(find.text('Рекорд: 500'), findsOneWidget);
      expect(find.text('Очищено линий: 7'), findsOneWidget);
      expect(find.text('Макс. комбо: ×4'), findsOneWidget);
      expect(find.text('Время: 2:05'), findsOneWidget);
      expect(find.text('Поставлено фигур: 9'), findsOneWidget);
      expect(find.text('Играть снова'), findsOneWidget);
      expect(find.text('В меню'), findsOneWidget);
    });

    testWidgets(
      'summary is hidden during active run and shown once on game over',
      (tester) async {
        final c = GameController(rng: Random(1));
        await tester.pumpWidget(
          localizedApp(
            home: GameScreen(
              controller: c,
              settings: AppSettingsController(),
              onMenu: () {},
            ),
            locale: const Locale('ru'),
          ),
        );
        expect(find.text('Итоги забега'), findsNothing);
        c.gameOver = true;
        c.notifyListeners();
        await tester.pump();
        expect(find.text('Итоги забега'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Итоги забега'), findsOneWidget);
      },
    );

    testWidgets(
      'Continue skips old effects and animates the next move and deal',
      (tester) async {
        final game = GameController(rng: Random(1));
        await game.newGame();
        game.tray = [
          for (var i = 0; i < 3; i++) TrayPiece(PieceCatalog.byId('E01'), i),
        ];
        game.board.fillRange(1, 8, 2);
        game.board.fillRange(9, 16, 3);
        expect(game.place(0, 0, 0), isTrue);
        await tester.pumpWidget(
          localizedApp(
            home: AppRoot(controller: game, settings: AppSettingsController()),
            locale: const Locale('ru'),
          ),
        );
        await tester.tap(find.text('Продолжить'));
        await tester.pump();
        final flash = find.byKey(const ValueKey('line-flash'));
        final deal = find.ancestor(
          of: find.byType(PieceCells),
          matching: find.byType(TweenAnimationBuilder<double>),
        );
        expect(flash, findsNothing);
        expect(deal, findsNothing);
        expect(game.place(1, 1, 0), isTrue);
        await tester.pump();
        expect(flash, findsOneWidget);
        expect(game.place(2, 2, 0), isTrue);
        await tester.pump();
        expect(deal, findsNWidgets(3));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('back to menu during run saves and Continue restores it', (
      tester,
    ) async {
      final snapshotStore = FakeGameSnapshotStore();
      final settings = AppSettingsController(store: FakeSettingsStore());
      await settings.load();
      final c = GameController(gameStore: snapshotStore, rng: Random(1));
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: c, settings: settings),
          locale: const Locale('ru'),
        ),
      );
      await tester.pump();
      expect(find.text('Продолжить'), findsNothing);
      await tester.tap(find.text('Играть'));
      await tester.pump();
      expect(find.text('Счёт'), findsOneWidget);
      expect(find.text('В меню'), findsOneWidget);

      c.score = 42;
      c.board[0] = 3;
      await tester.tap(find.text('В меню'));
      await tester.pumpAndSettle();
      expect(find.text('Сетка блоков'), findsOneWidget);
      expect(c.hasSavedGame, isTrue);
      expect(snapshotStore.stored, isNotNull);
      expect(find.text('Продолжить'), findsOneWidget);
      expect(find.text('Счёт: 42'), findsOneWidget);
      final thumbnail = tester.widget<BoardView>(find.byType(BoardView));
      expect(thumbnail.size, 140);
      expect(thumbnail.board, c.board);
      expect(thumbnail.animationsEnabled, isFalse);

      await tester.tap(find.text('Продолжить'));
      await tester.pump();
      expect(find.text('Счёт'), findsOneWidget);
      expect(c.score, 42);
      expect(c.board[0], 3);
    });

    testWidgets('failed save keeps Continue and retry writes the latest game', (
      tester,
    ) async {
      final store = FakeGameSnapshotStore();
      final game = GameController(gameStore: store, rng: Random(1));
      await game.newGame();
      await game.saveCurrentGame();
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: game, settings: AppSettingsController()),
          locale: const Locale('ru'),
        ),
      );
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();
      store.failWrites = true;
      game.score = 42;
      game.board[0] = 3;
      await tester.tap(find.text('В меню'));
      await tester.pumpAndSettle();
      expect(game.hasSavedGame, isFalse);
      expect(store.stored?.score, 0);
      expect(find.text('Повторить'), findsOneWidget);
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();
      expect(game.score, 42);
      expect(game.board[0], 3);
      store.failWrites = false;
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.text('Повторить'), findsNothing);
      expect(game.hasSavedGame, isTrue);
      expect(store.stored?.score, 42);
      expect(store.stored?.board[0], 3);
    });

    testWidgets(
      'a late save warning during a drag keeps a usable board at large font sizes',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final store = FakeGameSnapshotStore();
        final game = GameController(
          gameStore: store,
          rng: Random(1),
          runClock: tester.binding.clock.stopwatch(),
        );
        await game.newGame();
        game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
        await tester.pumpWidget(
          localizedApp(
            locale: const Locale('de'),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 480),
                textScaler: TextScaler.linear(1.8),
                padding: EdgeInsets.only(top: 24, bottom: 16),
              ),
              child: AppRoot(
                controller: game,
                settings: AppSettingsController(),
              ),
            ),
          ),
        );
        final play = find.byType(FilledButton).first;
        await tester.ensureVisible(play);
        await tester.pumpAndSettle();
        await tester.tap(play);
        await tester.pumpAndSettle();
        final rect = tester.getRect(find.byType(BoardView));
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(PieceCells).first),
        );
        await finger.moveTo(
          rect.topLeft +
              Offset(
                1.5 * rect.width / 8,
                2 * rect.width / 8 + dragLift(tester),
              ),
        );
        await tester.pump();
        expect(
          tester.widget<BoardView>(find.byType(BoardView)).preview?.valid,
          isTrue,
        );
        store.failWrites = true;
        await game.saveCurrentGame();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(BoardView)).width,
          greaterThanOrEqualTo(144),
        );
        await finger.up();
        expect(game.piecesPlaced, 0);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Speicherfehler'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
        final whenOpened = game.elapsedSeconds;
        await tester.pump(const Duration(seconds: 10));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(seconds: 5));
        expect(game.elapsedSeconds, whenOpened);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        expect(game.elapsedSeconds, greaterThan(whenOpened));
        expect(game.saveFailed, isTrue);
        store.failWrites = false;
        await tester.tap(find.byTooltip('Erneut versuchen'));
        await tester.pumpAndSettle();
        expect(game.saveFailed, isFalse);
        expect(tester.getRect(find.byType(BoardView)), rect);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    test('retry after a failed restart removes the previous game', () async {
      final store = FakeGameSnapshotStore();
      final game = GameController(gameStore: store);
      await game.newGame();
      game.score = 42;
      await game.saveCurrentGame();
      store.failWrites = true;
      await game.restart();
      expect(game.saveFailed, isTrue);
      expect(store.stored?.score, 42);
      store.failWrites = false;
      await game.retrySave();
      expect(game.saveFailed, isFalse);
      expect(store.stored, isNull);
    });

    testWidgets('new game from menu waits for confirmation', (tester) async {
      final snapshotStore = FakeGameSnapshotStore();
      final c = GameController(gameStore: snapshotStore, rng: Random(1));
      await c.newGame();
      c.score = 99;
      await c.saveCurrentGame();
      final settings = AppSettingsController();
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: c, settings: settings),
          locale: const Locale('ru'),
        ),
      );
      await tester.pump();
      expect(find.text('Продолжить'), findsOneWidget);
      await tester.tap(find.text('Новая игра'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Счёт: 99'),
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(snapshotStore.stored?.score, 99);
      expect(find.text('Продолжить'), findsOneWidget);
      await tester.tap(find.text('Новая игра'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Новая игра'),
        ),
      );
      await tester.pumpAndSettle();
      expect(c.score, 0);
      expect(snapshotStore.stored, isNull);
      expect(find.text('Счёт'), findsOneWidget);
    });

    testWidgets('restart dialog pauses play and cancel preserves the run', (
      tester,
    ) async {
      final store = FakeGameSnapshotStore();
      final game = GameController(
        gameStore: store,
        rng: Random(4),
        runClock: tester.binding.clock.stopwatch(),
      );
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.tap(find.text('Играть'));
      await tester.pumpAndSettle();
      expect(game.place(0, 0, 0), isTrue);
      await tester.pumpAndSettle();
      final score = game.score;
      final saved = store.stored!;
      await tester.tap(find.text('Заново'));
      await tester.pumpAndSettle();
      final time = game.elapsedSeconds;
      await tester.pump(const Duration(seconds: 8));
      expect(game.elapsedSeconds, time);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(game.elapsedSeconds, greaterThan(time));
      expect(game.score, score);
      expect(game.board, saved.board);
      expect(game.tray.first, isNull);
      expect(store.stored, same(saved));
      await tester.tap(find.text('Заново'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Новая игра'));
      await tester.pumpAndSettle();
      expect(game.score, 0);
      expect(game.best, score);
      expect(store.stored, isNull);
      expect(game.board.every((cell) => cell == -1), isTrue);
    });

    testWidgets('Continue after full restart restores the run', (tester) async {
      final snapshotStore = FakeGameSnapshotStore();
      final first = GameController(gameStore: snapshotStore, rng: Random(1));
      await first.newGame();
      first.score = 88;
      first.streak = 3;
      first.board[5] = 4;
      await first.saveCurrentGame();

      final second = GameController(gameStore: snapshotStore, rng: Random(2));
      expect(await second.loadSavedGame(), isTrue);
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: second, settings: AppSettingsController()),
          locale: const Locale('ru'),
        ),
      );
      await tester.pump();
      expect(find.text('Продолжить'), findsOneWidget);
      await tester.tap(find.text('Продолжить'));
      await tester.pump();
      expect(find.text('Счёт'), findsOneWidget);
      expect(second.score, 88);
      expect(second.streak, 3);
      expect(second.board[5], 4);
    });

    testWidgets('summary buttons restart or return to menu', (tester) async {
      final c = GameController(rng: Random(1))
        ..score = 55
        ..gameOver = true;
      var returned = false;
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: c,
            settings: AppSettingsController(),
            onMenu: () => returned = true,
          ),
          locale: const Locale('ru'),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Играть снова'));
      await tester.pump();
      expect(c.gameOver, isFalse);
      expect(c.score, 0);
      expect(find.text('Итоги забега'), findsNothing);

      c.gameOver = true;
      c.notifyListeners();
      await tester.pump();
      await tester.tap(find.text('В меню'));
      await tester.pump();
      expect(returned, isTrue);
    });

    testWidgets(
      'settings difficulty options persist and update controller level',
      (tester) async {
        final store = FakeSettingsStore();
        final settings = AppSettingsController(store: store);
        await settings.load();
        expect(settings.adaptiveDifficulty, 'off');
        final c = GameController(rng: Random(1));
        await tester.pumpWidget(
          localizedApp(
            home: AppRoot(controller: c, settings: settings),
            locale: const Locale('ru'),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Настройки'));
        await tester.pumpAndSettle();
        expect(find.text('Выкл.'), findsOneWidget);
        await tester.tap(find.text('Сложность'));
        await tester.pumpAndSettle();
        for (final label in ['Выкл.', 'Слабая', 'Средняя', 'Сильная']) {
          expect(
            find.descendant(
              of: find.byType(SimpleDialog),
              matching: find.text(label),
            ),
            findsOneWidget,
          );
        }
        await tester.tap(find.text('Сильная'));
        await tester.pumpAndSettle();
        expect(settings.adaptiveDifficulty, 'strong');
        expect(store.stored.adaptiveDifficulty, 'strong');
        expect(c.adjuster.level, AdaptiveDifficulty.strong);
        expect(find.text('Сильная'), findsOneWidget);
        expect(find.byType(SimpleDialog), findsNothing);
      },
    );
  });
}
