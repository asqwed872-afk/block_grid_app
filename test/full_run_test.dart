import 'dart:convert';
import 'dart:math';

import 'package:block_grid_app/game/best_score_store.dart';
import 'package:block_grid_app/game/difficulty_adjuster.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/game_snapshot.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/game/settings_store.dart';
import 'package:block_grid_app/main.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/run_summary_screen.dart';
import 'package:flutter/material.dart';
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
  const uiRuns = int.fromEnvironment('UI_RUNS_PER_SIZE', defaultValue: 1);
  for (final size in const [
    Size(360, 320),
    Size(320, 480),
    Size(360, 744),
    Size(800, 1024),
  ]) {
    testWidgets(
      'play from menu to summary using only pointer gestures on $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final rng = Random(size.height.toInt());
        final store = _RunStore();
        final game = GameController(
          rng: Random(102),
          gameStore: store,
          runClock: tester.binding.clock.stopwatch(),
        );
        final settings = AppSettingsController(
          initial: AppSettings(
            localeCode: 'ru',
            hapticsEnabled: false,
            animationsEnabled: size.width != 320,
          ),
        );
        await tester.pumpWidget(
          BlockGridApp(controller: game, settings: settings),
        );
        final board = find.byType(BoardView);
        final pieces = find.byType(PieceCells);
        final shapes = <String>{};
        var moves = 0;
        for (var run = 0; run < uiRuns; run++) {
          final hints = run.isEven == (size.height >= 640);
          await settings.setPreviewLinesEnabled(hints);
          await tester.tap(find.text('Играть'));
          await tester.pumpAndSettle();
          if (size.height == 320) {
            expect(find.byTooltip('В меню').hitTestable(), findsOneWidget);
            expect(find.byTooltip('Заново').hitTestable(), findsOneWidget);
            expect(tester.getSize(board).width, greaterThanOrEqualTo(150));
          }
          var choices = _legalMoves(game);
          expect(choices, isNotEmpty);
          while (choices.isNotEmpty) {
            final (slot, r, c) = choices[rng.nextInt(choices.length)];
            final piece = game.tray[slot]!.def;
            final index = game.tray.take(slot).nonNulls.length;
            final reason = '$size run $run move $moves ${piece.id} at ($r,$c)';
            shapes.add(piece.id);
            final rect = tester.getRect(board);
            final cell = rect.width / 8;
            final artwork = tester.widget<PieceCells>(pieces.at(index));
            expect(artwork.cellSize, lessThanOrEqualTo(cell), reason: reason);
            final start = tester.getCenter(pieces.at(index));
            final finger = await tester.startGesture(start);
            await finger.moveTo(rect.center);
            await tester.pump();
            // Measure the rendered ghost, independent of the layout formula.
            final lift = rect.center.dy - tester.getBottomLeft(pieces.last).dy;
            final target =
                rect.topLeft +
                Offset(
                  (c + piece.width / 2) * cell,
                  (r + piece.height) * cell + lift,
                );
            expect(
              (Offset.zero & size).contains(target),
              isTrue,
              reason: reason,
            );
            await finger.moveTo(target);
            await tester.pump();
            final expected = {
              for (final (dr, dc) in piece.cells) (r + dr, c + dc),
            };
            final preview = tester.widget<BoardView>(board).preview!;
            expect(preview.valid, isTrue, reason: reason);
            expect(preview.cells, expected, reason: reason);
            final full = game.previewAt(slot, r, c);
            expect(
              preview.rowsToClear,
              hints ? full.rowsToClear : isEmpty,
              reason: reason,
            );
            expect(
              preview.colsToClear,
              hints ? full.colsToClear : isEmpty,
              reason: reason,
            );
            final score = game.score + game.scoreFor(full).gained;
            await finger.up();
            await tester.pumpAndSettle();
            moves++;
            expect(game.lastPlacedCells, expected, reason: reason);
            expect(game.lastClearedRows, full.rowsToClear, reason: reason);
            expect(game.lastClearedCols, full.colsToClear, reason: reason);
            expect(game.score, score, reason: reason);
            choices = _legalMoves(game);
            if (choices.isEmpty) break;
            expect((await store.load())?.board, game.board, reason: reason);
            if (game.piecesPlaced == 4) {
              await tester.binding.handlePopRoute();
              await tester.pumpAndSettle();
              await tester.tap(find.text('Продолжить'));
              await tester.pumpAndSettle();
              expect(game.score, score);
            }
          }
          expect(find.byType(RunSummaryScreen), findsOneWidget);
          expect(find.text('Счёт: ${game.score}'), findsOneWidget);
          expect(store.json, isNull);
          expect(find.text('В меню').hitTestable(), findsOneWidget);
          await tester.tap(find.text('В меню'));
          await tester.pumpAndSettle();
          expect(find.text('Продолжить'), findsNothing);
        }
        if (uiRuns > 1) {
          debugPrint(
            '$size $uiRuns games, $moves drags, ${shapes.length} distinct shapes',
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
        game.dispose();
        settings.dispose();
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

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
          game.tickSecond();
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
