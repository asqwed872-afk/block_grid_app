import 'dart:async';
import 'dart:math';

import 'package:block_grid_app/game/best_score_store.dart';
import 'package:block_grid_app/game/difficulty_adjuster.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/models.dart';
import 'package:block_grid_app/game/piece_catalog.dart';
import 'package:block_grid_app/game/piece_generator.dart';
import 'package:block_grid_app/game/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeStore implements BestScoreStore {
  int value;
  bool failSave = false;
  int attempts = 0;
  Completer<void>? blockedRead;
  Completer<void>? blockedSave;
  FakeStore(this.value);
  @override
  Future<int> load() async {
    final old = value;
    if (blockedRead != null) await blockedRead!.future;
    return old;
  }

  @override
  Future<void> save(int v) async {
    attempts++;
    if (blockedSave != null) await blockedSave!.future;
    if (failSave) throw StateError('Save failed');
    value = v;
  }

  @override
  Future<void> clear() async => value = 0;
}

PieceDef byId(String id) => PieceCatalog.byId(id);

GameController controllerWith(List<String> trayIds) {
  final c = GameController(rng: Random(42));
  c.tray = trayIds.map<TrayPiece?>((id) => TrayPiece(byId(id), 0)).toList();
  c.gameOver = false;
  return c;
}

void main() {
  group('catalog', () {
    test('has all classes with expected sizes', () {
      expect(PieceCatalog.easy.length, 10);
      expect(PieceCatalog.medium.length, 14);
      expect(PieceCatalog.hard.length, 10);
      expect(byId('E01').cells.length, 1);
      expect(byId('E06').cells.length, 4);
      expect(byId('M01').cells.length, 4);
      expect(byId('H03').cells.length, 9);
      expect(byId('H10').cells.length, 8); // XXX / X.X / XXX
      expect(byId('M05').cells.length, 4);
    });
  });

  group('placement', () {
    test(
      'bounded search agrees with all 64 anchors including the last corner',
      () {
        final game = GameController(rng: Random(1));
        final rng = Random(82);
        for (final cls in PieceClass.values) {
          for (final piece in PieceCatalog.byClass(cls)) {
            final lastRow = 7 - piece.cells.map((p) => p.$1).reduce(max);
            final lastCol = 7 - piece.cells.map((p) => p.$2).reduce(max);
            game.board.fillRange(0, 64, 1);
            expect(game.isPlayable(piece), isFalse, reason: piece.id);
            for (final (r, c) in piece.cells) {
              game.board[(lastRow + r) * 8 + lastCol + c] = -1;
            }
            expect(game.isPlayable(piece), isTrue, reason: piece.id);
            for (var i = 1; i < 10; i++) {
              game.board = List.generate(
                64,
                (_) => rng.nextInt(10) < i ? 0 : -1,
              );
              final any = Iterable.generate(64)
                  .any((n) => game.canPlace(piece, n ~/ 8, n % 8));
              expect(
                game.isPlayable(piece),
                any,
                reason: '${piece.id} density $i',
              );
            }
          }
        }
      },
    );

    test('preview matches a filled board copy at every legal anchor for all shapes', () {
      final rng = Random(42);
      final game = GameController(rng: rng);
      for (final cls in PieceClass.values) {
        for (final piece in PieceCatalog.byClass(cls)) {
          game.tray[0] = TrayPiece(piece, 1);
          for (var row = 0; row <= 8 - piece.height; row++) {
            for (var col = 0; col <= 8 - piece.width; col++) {
              final board = List.generate(
                64,
                (_) => rng.nextInt(5) == 0 ? -1 : 0,
              );
              for (final (dr, dc) in piece.cells) {
                board[(row + dr) * 8 + col + dc] = -1;
              }
              game.board = List.of(board);
              final preview = game.previewAt(0, row, col);
              final where = '${piece.id} at ($row, $col)';
              expect(preview.valid, isTrue, reason: where);
              expect(game.board, board, reason: where);
              for (final (dr, dc) in piece.cells) {
                board[(row + dr) * 8 + col + dc] = 1;
              }
              final rows = <int>{};
              final cols = <int>{};
              for (var i = 0; i < 8; i++) {
                if (!board.sublist(i * 8, i * 8 + 8).contains(-1)) rows.add(i);
                if (!List.generate(8, (j) => board[8 * j + i]).contains(-1)) {
                  cols.add(i);
                }
              }
              expect(preview.rowsToClear, rows, reason: where);
              expect(preview.colsToClear, cols, reason: where);
            }
          }
        }
      }
    });

    test('rejects out-of-bounds and overlapping anchors', () {
      final c = controllerWith(['E02', 'E01', 'E01']); // XX horizontal
      expect(c.canPlace(byId('E02'), 0, 7), isFalse); // col 8 OOB
      expect(c.canPlace(byId('E02'), -1, 0), isFalse);
      c.board[0] = 1; // (0,0) occupied
      expect(c.canPlace(byId('E02'), 0, 0), isFalse);
      expect(c.canPlace(byId('E02'), 0, 1), isTrue);
    });

    test('piece fitting in exactly one anchor is playable', () {
      final c = controllerWith(['E01', 'E01', 'E01']);
      for (var i = 0; i < 64; i++) {
        c.board[i] = 1;
      }
      c.board[8 * 3 + 5] = -1; // only (3,5) empty
      expect(c.isPlayable(byId('E01')), isTrue);
      expect(c.isPlayable(byId('E02')), isFalse);
    });
  });

  group('clearing and scoring', () {
    GameController boardWithRow0MissingLast() {
      final c = controllerWith(['E01', 'E01', 'E01']);
      for (var col = 0; col < 7; col++) {
        c.board[col] = 2; // row 0, cols 0..6
      }
      return c;
    }

    test('row-only clear awards 1 cell + 10', () {
      final c = boardWithRow0MissingLast();
      expect(c.place(0, 0, 7), isTrue);
      expect(c.score, 11);
      expect(c.board.every((v) => v == -1), isTrue);
      // v2 animation inputs
      expect(c.lastPlacedCells, {(0, 7)});
      expect(c.lastClearedRows, {0});
      expect(c.lastClearedCols, isEmpty);
      expect(c.placementSeq, greaterThan(0));
    });

    test('column-only clear', () {
      final c = controllerWith(['E01', 'E01', 'E01']);
      for (var row = 1; row < 8; row++) {
        c.board[row * 8] = 2;
      }
      expect(c.place(0, 0, 0), isTrue);
      expect(c.score, 11);
      expect(c.board.every((v) => v == -1), isTrue);
    });

    test('simultaneous row+column clear, intersection once', () {
      final c = controllerWith(['E01', 'E04', 'E01']);
      for (var col = 1; col < 8; col++) {
        c.board[col] = 2; // row0 cols1..7
      }
      for (var row = 1; row < 8; row++) {
        c.board[row * 8] = 2; // col0 rows1..7
      }
      // placing E01 at (0,0) completes row0 and col0: L=2 -> lineBase 30
      expect(c.place(0, 0, 0), isTrue);
      expect(c.score, 1 + 30);
      expect(c.board.every((v) => v == -1), isTrue);
    });
  });

  group('scoring pure', () {
    test('line examples 1..4', () {
      expect(Scoring.lineBase(1), 10);
      expect(Scoring.lineBase(2), 30);
      expect(Scoring.lineBase(3), 60);
      expect(Scoring.lineBase(4), 100);
    });

    test('combo increments, resets, caps at x5, applies to lines only', () {
      var streak = 0;
      var r = Scoring.score(cells: 4, lines: 1, streakBefore: streak);
      streak = r.newStreak;
      expect(r.gained, 4 + 10); // mult 1
      r = Scoring.score(cells: 4, lines: 1, streakBefore: streak);
      streak = r.newStreak;
      expect(r.gained, 4 + 20); // mult 2
      r = Scoring.score(cells: 4, lines: 0, streakBefore: streak);
      expect(r.gained, 4);
      expect(r.newStreak, 0);
      r = Scoring.score(cells: 1, lines: 1, streakBefore: 9);
      expect(r.gained, 1 + 10 * 5); // cap
      expect(r.multiplier, 5);
    });
  });

  group('tray and game over', () {
    test('tray refills only after all three placed', () {
      final c = controllerWith(['E01', 'E01', 'E01']);
      c.place(0, 0, 0);
      expect(c.tray.whereType<TrayPiece>().length, 2);
      c.place(1, 0, 1); // slot 1 still E01
      expect(c.tray.whereType<TrayPiece>().length, 1);
      c.place(2, 0, 2);
      expect(c.tray.whereType<TrayPiece>().length, 3); // fresh tray
      expect(c.gameOver, isFalse);
    });

    test('game over when no remaining piece fits', () {
      final c = controllerWith(['E01', 'H03', 'H03']);
      for (var i = 0; i < 64; i++) {
        c.board[i] = 1;
      }
      for (var i = 0; i < 8; i++) {
        c.board[i * 8 + i] = -1; // diagonal holes: no line is full, no 3x3 fits
      }
      c.place(0, 0, 0); // uses E01; row0/col0 clear, but H03 still fits nowhere
      expect(c.gameOver, isTrue);
    });

    test('no game over while any remaining piece fits', () {
      final c = controllerWith(['E01', 'E01', 'E01']);
      c.board[0] = -1;
      c.place(1, 0, 0);
      expect(c.gameOver, isFalse);
    });

    test('unplayable piece becomes playable after a clear', () {
      // Board full except (1,0): E02 (XX) fits nowhere, E01 fits the single cell.
      // Placing E01 at (1,0) completes row 1 AND column 0; both clear,
      // freeing row 1 so E02 becomes playable.
      final c = controllerWith(['E02', 'E01', 'E01']);
      for (var i = 0; i < 64; i++) {
        c.board[i] = 1;
      }
      c.board[8] = -1; // (1,0)
      expect(c.isTrayPlayable(0), isFalse);
      expect(c.isTrayPlayable(1), isTrue);
      expect(c.place(1, 1, 0), isTrue);
      expect(c.isTrayPlayable(0), isTrue);
      expect(c.gameOver, isFalse);
    });
  });

  group('generator', () {
    test('first two hands contain no Hard', () {
      final g = PieceGenerator(Random(7));
      for (var hand = 0; hand < 2; hand++) {
        final tray = g.dealTray(
          probs: const ClassProbabilities(easy: 0.5, medium: 0.35, hard: 0.15),
          dealtHandIndex: hand,
        );
        expect(tray.every((p) => p.cls != PieceClass.hard), isTrue);
      }
    });

    test('at most two Hard per tray over many deals', () {
      final g = PieceGenerator(Random(11));
      for (var i = 0; i < 500; i++) {
        final tray = g.dealTray(
          probs: const ClassProbabilities(easy: 0.3, medium: 0.35, hard: 0.35),
          dealtHandIndex: 5,
        );
        final hard = tray.where((p) => p.cls == PieceClass.hard).length;
        expect(hard, lessThanOrEqualTo(2));
        expect(
          tray
                  .where((p) => p.cls == PieceClass.hard)
                  .map((p) => p.id)
                  .toSet()
                  .length ==
              3,
          isFalse,
          reason: 'no 3 identical Hard',
        );
      }
    });
  });

  group('adjuster', () {
    DifficultyAdjuster feed(adjuster, int lines, double occ, int n) {
      for (var i = 0; i < n; i++) {
        adjuster.recordPlacement(linesCleared: lines, occupancy: occ);
      }
      return adjuster;
    }

    test('neutral probs', () {
      final p = DifficultyAdjuster().probabilitiesFor(0);
      expect(p.easy, closeTo(0.50, 1e-9));
      expect(p.medium, closeTo(0.35, 1e-9));
      expect(p.hard, closeTo(0.15, 1e-9));
    });

    test('score shift caps at +10', () {
      final p = DifficultyAdjuster().probabilitiesFor(100000);
      expect(p.hard, closeTo(0.25, 1e-9)); // 15+10
      expect(p.easy, closeTo(0.40, 1e-9));
    });

    test('hot form +10 after window with >=4 lines', () {
      final a = feed(DifficultyAdjuster(), 0, 0.3, 11);
      a.recordPlacement(linesCleared: 4, occupancy: 0.3);
      expect(a.formShift, 10);
      final p = a.probabilitiesFor(0);
      expect(p.hard, closeTo(0.25, 1e-9));
    });

    test('struggle precedence over score shift', () {
      final a = DifficultyAdjuster();
      for (var i = 0; i < 12; i++) {
        a.recordPlacement(linesCleared: 0, occupancy: 0.7);
      }
      expect(a.struggle, isTrue);
      final p = a.probabilitiesFor(100000); // score alone would be +10
      expect(p.easy, closeTo(0.60, 1e-9));
      expect(p.hard, closeTo(0.05, 1e-9));
      expect(p.medium, closeTo(0.35, 1e-9));
    });

    test('struggle requires both 0 lines and >=65% occupancy', () {
      final a = DifficultyAdjuster();
      for (var i = 0; i < 12; i++) {
        a.recordPlacement(linesCleared: 0, occupancy: 0.5);
      }
      expect(a.struggle, isFalse);
      expect(a.formShift, 0);
    });

    test('total clamp max +20', () {
      final a = feed(DifficultyAdjuster(), 1, 0.3, 12); // 12 lines -> hot
      expect(a.formShift, 10);
      final p = a.probabilitiesFor(100000); // +10 +10 = +20 cap
      expect(p.hard, closeTo(0.35, 1e-9));
      expect(p.easy, closeTo(0.30, 1e-9));
    });
  });

  group('best score', () {
    test('loads, updates and persists through fake store', () async {
      final store = FakeStore(50);
      final c = GameController(store: store, rng: Random(3));
      await c.loadBest();
      expect(c.best, 50);
      c.tray = <TrayPiece?>[
        TrayPiece(byId('E04'), 0),
        TrayPiece(byId('E01'), 0),
        TrayPiece(byId('E01'), 0),
      ];
      for (var i = 0; i < 64; i++) {
        c.board[i] = -1;
      }
      for (var col = 3; col < 8; col++) {
        c.board[col] = 1;
      }
      c.place(0, 0, 0); // completes row 0: 3 cells + 10 = 13 -> score 13 < 50
      expect(c.best, 50);
      expect(store.value, 50);
      // Force a bigger gain: next placement clearing a line with combo-free 60+
      c.score = 40;
      c.streak = 0;
      c.tray[0] = TrayPiece(byId('E01'), 0);
      for (var col = 1; col < 8; col++) {
        c.board[8 + col] = 1;
      }
      c.board[8] = -1;
      c.place(0, 1, 0); // +11 -> 51 > 50
      expect(c.best, 51);
      await c.loadBest();
      expect(store.value, 51);
    });

    test(
      'a failed record write can be retried even after restarting',
      () async {
        final store = FakeStore(0)..failSave = true;
        final c = GameController(store: store, rng: Random(3));
        c.tray[0] = TrayPiece(byId('E01'), 0);
        c.place(0, 0, 0);
        await Future<void>.delayed(Duration.zero);
        expect(c.bestSaveFailed, isTrue);
        expect(c.best, 1);
        expect(store.value, 0);
        await c.restart();
        store.failSave = false;
        await c.retrySave();
        expect(store.value, 1);
        expect(c.bestSaveFailed, isFalse);
      },
    );

    test(
      'pausing retries a failed record once and never rewrites a saved record',
      () async {
        final store = FakeStore(0)..failSave = true;
        final game = GameController(store: store);
        game.tray[0] = TrayPiece(byId('E01'), 0);
        game.place(0, 0, 0);
        await game.saveCurrentGame();
        expect(store.attempts, 2);
        expect(game.bestSaveFailed, isTrue);
        store.failSave = false;
        await Future.wait([game.saveCurrentGame(), game.retrySave()]);
        expect(store.attempts, 3);
        expect(store.value, 1);
        expect(game.bestSaveFailed, isFalse);
        await game.saveCurrentGame();
        expect(store.attempts, 3);
      },
    );

    test('a pending pause retry cannot undo an intentional reset', () async {
      final store = FakeStore(0)
        ..blockedSave = Completer<void>()
        ..failSave = true;
      final game = GameController(store: store);
      game.tray[0] = TrayPiece(byId('E01'), 0);
      game.place(0, 0, 0);
      final pause = game.saveCurrentGame();
      final reset = game.resetBest();
      store.blockedSave!.complete();
      await pause;
      expect(await reset, isTrue);
      store.failSave = false;
      await game.saveCurrentGame();
      expect(store.attempts, 1);
      expect(store.value, 0);
      expect(game.best, 0);
      expect(game.bestSaveFailed, isFalse);
    });

    test('a delayed read cannot undo a later reset', () async {
      final store = FakeStore(91)..blockedRead = Completer<void>();
      final game = GameController(store: store)..best = 91;
      final loading = game.loadBest();
      await Future<void>.delayed(Duration.zero);
      expect(await game.resetBest(), isTrue);
      store.blockedRead!.complete();
      await loading;
      expect(store.value, 0);
      expect(game.best, 0);
    });

    test('a delayed write cannot undo a later reset', () async {
      final store = FakeStore(0)..blockedSave = Completer<void>();
      final c = GameController(store: store, rng: Random(3));
      c.tray[0] = TrayPiece(byId('E01'), 0);
      c.place(0, 0, 0);
      await Future<void>.delayed(Duration.zero);
      final reset = c.resetBest();
      await Future<void>.delayed(Duration.zero);
      store.blockedSave!.complete();
      expect(await reset, isTrue);
      expect(store.value, 0);
      expect(c.best, 0);
    });
  });
}
