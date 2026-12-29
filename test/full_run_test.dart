import 'dart:convert';
import 'dart:math';

import 'package:block_grid_app/game/best_score_store.dart';
import 'package:block_grid_app/game/difficulty_adjuster.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/game_snapshot.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _RunStore implements GameSnapshotStore {
  String? json;

  @override
  Future<void> save(GameSnapshot snapshot) async =>
      json = jsonEncode(snapshot.toJson());

  @override
  Future<void> clear() async => json = null;

  @override
  Future<GameSnapshot?> load() async => json == null
      ? null
      : GameSnapshot.fromJson(jsonDecode(json!) as Map<String, dynamic>);
}

class _BestStore implements BestScoreStore {
  int value = 0;
  @override
  Future<int> load() async => value;
  @override
  Future<void> save(int score) async => value = score;
  @override
  Future<void> clear() async => value = 0;
}

typedef _Move = (int, int, int);

// Independently enumerate placements instead of trusting the end-of-game check.
List<_Move> _legalMoves(GameController game) {
  final moves = <_Move>[];
  for (var slot = 0; slot < game.tray.length; slot++) {
    final piece = game.tray[slot];
    if (piece == null) continue;
    for (var r = 0; r <= 8 - piece.def.height; r++) {
      for (var c = 0; c <= 8 - piece.def.width; c++) {
        if (piece.def.cells.every(
          (p) => game.board[(r + p.$1) * 8 + c + p.$2] == -1,
        )) {
          moves.add((slot, r, c));
        }
      }
    }
  }
  return moves;
}

void main() {
  const runs = int.fromEnvironment('RUNS_PER_LEVEL', defaultValue: 3);
  for (final level in AdaptiveDifficulty.values) {
    test('whole games and cold resumes at ${level.name} difficulty', () async {
      var moves = 0;
      var resumes = 0;
      var lines = 0;
      var combos = 0;
      var capped = 0;
      final bestStore = _BestStore();
      for (var seed = 0; seed < runs; seed++) {
        final store = _RunStore();
        final rng = Random(seed);
        GameController create() => GameController(
          rng: Random(rng.nextInt(1 << 30)),
          gameStore: store,
          store: bestStore,
        )..setDifficultyLevel(level);
        var game = create();
        await game.loadBest();
        await game.newGame();
        var score = 0;
        var streak = 0;
        var options = _legalMoves(game);
        expect(options, isNotEmpty);
        while (options.isNotEmpty) {
          // Alternate arbitrary legal moves with games that prioritize clears.
          var selected = options[rng.nextInt(options.length)];
          if (seed.isOdd) {
            var mostLines = 0;
            for (final (s, r, c) in options) {
              final count = game.previewAt(s, r, c).linesToClear;
              if (count > mostLines) {
                selected = (s, r, c);
                mostLines = count;
              }
            }
          }
          final (slot, row, col) = selected;
          final label = 'seed $seed move ${game.piecesPlaced}';
          final piece = game.tray[slot]!;
          final expected = List.of(game.board);
          for (final (dr, dc) in piece.def.cells) {
            expected[(row + dr) * 8 + col + dc] = piece.colorIndex;
          }
          final full =
              [
                    for (var i = 0; i < 8; i++) ...[
                      List.generate(8, (j) => i * 8 + j),
                      List.generate(8, (j) => j * 8 + i),
                    ],
                  ]
                  .where((line) => line.every((index) => expected[index] >= 0))
                  .toList();
          for (final index in full.expand((line) => line)) {
            expected[index] = -1;
          }
          streak = full.isEmpty ? 0 : streak + 1;
          if (streak >= 2) combos++;
          if (streak >= 5) capped++;
          final bonus =
              5 * full.length * (full.length + 1) * min<int>(streak, 5);
          score += piece.def.cells.length + bonus;
          final projected = game.scoreFor(game.previewAt(slot, row, col));
          expect(game.score + projected.gained, score, reason: label);
          lines += full.length;
          moves++;
          game.elapsedSeconds++;
          expect(game.place(slot, row, col), isTrue, reason: label);
          expect(game.score, score, reason: label);
          expect(game.streak, streak, reason: label);
          expect(game.board, expected, reason: label);
          options = _legalMoves(game);
          expect(game.gameOver, options.isEmpty, reason: label);
          // Let the move's own asynchronous writes finish, without forcing a save.
          await Future<void>.delayed(Duration.zero);
          expect(bestStore.value, game.best, reason: label);
          if (game.gameOver) break;
          expect(store.json, isNotNull, reason: label);
          if (game.piecesPlaced % 5 == 0) {
            final before = store.json;
            game.dispose();
            game = create();
            await game.loadBest();
            expect(await game.loadSavedGame(), isTrue, reason: label);
            expect(game.board, expected, reason: label);
            expect(game.score, score, reason: label);
            expect(game.elapsedSeconds, game.piecesPlaced, reason: label);
            await game.saveCurrentGame();
            expect(store.json, before, reason: label);
            resumes++;
          }
        }
        expect(game.canContinue, isFalse);
        expect(store.json, isNull);
        game.dispose();
      }
      if (runs > 3) {
        debugPrint(
          '${level.name}: $runs games, $moves moves, $lines lines, $resumes cold resumes, $combos combos, $capped capped',
        );
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
