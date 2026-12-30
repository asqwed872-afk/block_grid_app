import 'dart:math';

import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/models.dart';
import 'package:block_grid_app/game/piece_catalog.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'drag_helper.dart';
import 'test_locale_helper.dart';

class _CountingGame extends GameController {
  int searches = 0;

  @override
  bool isTrayPlayable(int slot) {
    searches++;
    return super.isTrayPlayable(slot);
  }
}

void main() {
  testWidgets(
    'the first move hint uses only free space and never shifts the board',
    (tester) async {
      tester.view.physicalSize = const Size(360, 744);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(1));
      await game.newGame();
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.pumpAndSettle();
      final hint = find.text('Перетащите фигуру на поле');
      final board = find.byType(BoardView);
      final pieces = find.byType(PieceCells);
      final rect = tester.getRect(board);
      expect(tester.getTopLeft(hint).dy, greaterThan(rect.bottom));
      expect(
        tester.getBottomLeft(hint).dy,
        lessThan(tester.getTopLeft(pieces.first).dy),
      );
      final finger = await tester.startGesture(tester.getCenter(pieces.first));
      await finger.moveTo(rect.center);
      await tester.pump();
      expect(hint, findsNothing);
      expect(tester.getRect(board), rect);
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(hint, findsOneWidget);
      tester.view.physicalSize = const Size(320, 480);
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      tester.view.physicalSize = const Size(360, 744);
      await tester.pumpAndSettle();
      expect(game.place(0, 0, 0), isTrue);
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      expect(tester.getRect(board), rect);
      await game.newGame();
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('a tiny split window pauses play and restores the same board', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = GameController(
      rng: Random(1),
      runClock: tester.binding.clock.stopwatch(),
    );
    await game.newGame();
    game.board[5] = 3;
    final piece = game.tray.first;
    var exited = false;
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(
          controller: game,
          settings: AppSettingsController(),
          onMenu: () => exited = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PieceCells).first),
    );
    await finger.moveTo(tester.getCenter(find.byType(BoardView)));
    await tester.pump();
    tester.view.physicalSize = const Size(360, 130);
    await tester.pumpAndSettle();
    await finger.up();
    expect(tester.takeException(), isNull);
    expect(find.byType(BoardView), findsNothing);
    expect(find.text('Увеличьте окно, чтобы продолжить игру.'), findsOneWidget);
    final time = game.elapsedSeconds;
    await tester.pump(const Duration(seconds: 8));
    expect(game.elapsedSeconds, time);
    tester.view.physicalSize = const Size(360, 320);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(game.elapsedSeconds, greaterThan(time));
    expect(game.board[5], 3);
    expect(game.tray.first, same(piece));
    expect(game.piecesPlaced, 0);
    expect(tester.widget<BoardView>(find.byType(BoardView)).preview, isNull);
    tester.view.physicalSize = const Size(170, 320);
    await tester.pumpAndSettle();
    await tester.tap(find.text('В меню'));
    expect(exited, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in const [Size(220, 232), Size(240, 320)]) {
    testWidgets('a short vertical drag reaches the bottom row on $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(1));
      await game.newGame();
      game.tray[1] = TrayPiece(PieceCatalog.byId('E01'), 0);
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: game,
            settings: AppSettingsController(),
            onMenu: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(BoardView));
      final target =
          board.bottomLeft + Offset(3.5 * board.width / 8, dragLift(tester));
      final start = Offset(
        target.dx,
        tester.getCenter(find.byType(PieceCells).at(1)).dy,
      );
      final tap = await tester.startGesture(start);
      await tap.moveBy(const Offset(0, -10));
      await tester.pump();
      expect(tester.widget<BoardView>(find.byType(BoardView)).preview, isNull);
      await tap.up();
      final cancel = await tester.startGesture(start);
      await cancel.moveTo(board.center);
      await cancel.moveTo(start);
      await cancel.up();
      await tester.pumpAndSettle();
      expect(game.piecesPlaced, 0);
      final drag = await tester.startGesture(start);
      await drag.moveTo(target);
      await drag.up();
      await tester.pumpAndSettle();
      expect(game.lastPlacedCells, {
        (7, 3),
      }, reason: 'Travel ${start.dy - target.dy}');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final size in const [
    Size(320, 480),
    Size(360, 640),
    Size(360, 744),
    Size(800, 1024),
  ]) {
    testWidgets('a piece dragged back to its tray cancels on $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(1));
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: game,
            settings: AppSettingsController(),
            onMenu: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pieces = find.byType(PieceCells);
      final board = find.byType(BoardView);
      final rect = tester.getRect(board);
      final start = tester.getCenter(pieces.first);
      final finger = await tester.startGesture(start);
      await finger.moveTo(rect.center);
      await tester.pump();
      final lift = rect.center.dy - tester.getBottomLeft(pieces.last).dy;
      expect(lift, inInclusiveRange(27.99, 80.01));
      await finger.moveTo(start);
      await tester.pump();
      expect(tester.widget<BoardView>(board).preview?.valid, isFalse);
      await finger.up();
      await tester.pumpAndSettle();
      expect(game.piecesPlaced, 0);
      final next = await tester.startGesture(start);
      final lastCell = rect.bottomLeft + Offset(1.5 * rect.width / 8, lift);
      expect(lastCell.dy, lessThan(start.dy - 18));
      await next.moveTo(lastCell);
      await tester.pump();
      expect(tester.widget<BoardView>(board).preview?.cells, {(7, 1)});
      await next.up();
      await tester.pumpAndSettle();
      expect(game.lastPlacedCells, {(7, 1)});
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'a drag reuses tray availability until a move changes the board',
    (tester) async {
      final game = _CountingGame();
      game.tray = [
        TrayPiece(PieceCatalog.byId('E01'), 0),
        TrayPiece(PieceCatalog.byId('H03'), 1),
        null,
      ];
      // A filled row every three cells blocks the square until the top row clears.
      game.board.fillRange(1, 8, 2);
      for (final row in [3, 6]) {
        game.board.fillRange(row * 8, row * 8 + 7, 2);
      }
      final settings = AppSettingsController();
      await settings.setAnimationsEnabled(false);
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: game, settings: settings),
        ),
      );
      final pieces = find.byType(PieceCells);
      double opacity() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: pieces.at(game.tray.first == null ? 0 : 1),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(opacity(), 0.35);
      final before = game.searches;
      expect(before, greaterThan(0));
      final blocked = find.text('Нет места');
      await tester.tap(pieces.last);
      await tester.pump();
      expect(blocked, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(blocked, findsNothing);
      final rect = tester.getRect(find.byType(BoardView));
      final big = await tester.startGesture(tester.getCenter(pieces.last));
      await big.moveTo(rect.center);
      await tester.pump();
      expect(blocked, findsOneWidget);
      await big.up();
      await tester.pump();
      expect(blocked, findsNothing);
      expect(game.piecesPlaced, 0);
      final cell = rect.width / 8;
      final finger = await tester.startGesture(tester.getCenter(pieces.first));
      for (var r = 7; r >= 0; r--) {
        await finger.moveTo(
          rect.topLeft + Offset(cell / 2, cell * (r + 1) + dragLift(tester)),
        );
        await tester.pump();
        expect(game.searches, before);
      }
      await finger.up();
      await tester.pump();
      expect(game.lastLines, 1);
      expect(game.searches, greaterThan(before));
      expect(opacity(), 1);
      await tester.tap(pieces.first);
      await tester.pump();
      expect(blocked, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'system reduced motion keeps static hints and the saved preference',
    (tester) async {
      final game = GameController(rng: Random(1));
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
      game.board.fillRange(1, 8, 2);
      final settings = AppSettingsController();
      Widget screen(bool reduce) => localizedApp(
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: reduce,
            size: const Size(360, 720),
          ),
          child: GameScreen(controller: game, settings: settings),
        ),
      );
      await tester.pumpWidget(screen(true));
      final board = find.byType(BoardView);
      final pieces = find.byType(PieceCells);
      expect(tester.widget<BoardView>(board).animationsEnabled, isFalse);
      expect(settings.animationsEnabled, isTrue);
      expect(
        find.ancestor(
          of: pieces,
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
      final rect = tester.getRect(board);
      final cell = rect.width / 8;
      final finger = await tester.startGesture(tester.getCenter(pieces.first));
      await finger.moveTo(
        rect.topLeft + Offset(cell / 2, cell + dragLift(tester)),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('preview-lines')), findsOneWidget);
      expect(find.text('+11'), findsOneWidget);
      await finger.cancel();
      await tester.pump();
      expect(pieces, findsNWidgets(3));
      await tester.pumpWidget(screen(false));
      expect(tester.widget<BoardView>(board).animationsEnabled, isTrue);
      await tester.pumpWidget(screen(true));
      game.gameOver = true;
      game.notifyListeners();
      await tester.pump();
      expect(
        find.ancestor(
          of: find.text('Итоги забега'),
          matching: find.byType(TweenAnimationBuilder<double>),
        ),
        findsNothing,
      );
      expect(find.text('Играть снова'), findsOneWidget);
      expect(settings.animationsEnabled, isTrue);
    },
  );

  for (final resize in [false, true]) {
    testWidgets(
      '${resize ? "resize" : "backgrounding"} cancels the drag without placing on release',
      (tester) async {
        final lifecycle = tester.binding.handleAppLifecycleStateChanged;
        lifecycle(AppLifecycleState.resumed);
        addTearDown(() => lifecycle(AppLifecycleState.resumed));
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final game = GameController(rng: Random(1));
        await game.newGame();
        game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
        await tester.pumpWidget(
          localizedApp(
            home: GameScreen(
              controller: game,
              settings: AppSettingsController(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final board = find.byType(BoardView);
        final pieces = find.byType(PieceCells);
        Future<TestGesture> start() async {
          final finger = await tester.startGesture(
            tester.getCenter(pieces.first),
          );
          final rect = tester.getRect(board);
          final cell = rect.width / 8;
          await finger.moveTo(
            rect.topLeft + Offset(1.5 * cell, 2 * cell + dragLift(tester)),
          );
          await tester.pump();
          expect(tester.widget<BoardView>(board).preview?.valid, isTrue);
          return finger;
        }

        final first = await start();
        if (resize) {
          tester.view.physicalSize = const Size(320, 520);
        } else {
          lifecycle(AppLifecycleState.inactive);
          lifecycle(AppLifecycleState.paused);
          await tester.pump(const Duration(seconds: 20));
          lifecycle(AppLifecycleState.resumed);
        }
        await tester.pump();
        expect(tester.widget<BoardView>(board).preview, isNull);
        expect(pieces, findsNWidgets(3));
        await first.up();
        expect(game.piecesPlaced, 0);
        expect(game.tray.first?.def.id, 'E01');
        final next = await start();
        await next.up();
        await tester.pumpAndSettle();
        expect(game.lastPlacedCells, {(1, 1)});
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'red pieces leave the occupied cell visible until the drag moves away',
    (tester) async {
      final game = GameController(rng: Random(1));
      game.tray[0] = TrayPiece(PieceCatalog.byId('E06'), 3);
      game.board[2] = 3;
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(BoardView));
      final cell = board.width / 8;
      final pieces = find.byType(PieceCells);
      final finger = await tester.startGesture(tester.getCenter(pieces.first));
      await finger.moveTo(
        board.topLeft + Offset(3 * cell, 2 * cell + dragLift(tester)),
      );
      await tester.pump();
      expect(tester.widget<PieceCells>(pieces.last).opacity, lessThan(0.5));
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      await finger.moveBy(Offset(cell, 0));
      await tester.pump();
      expect(find.byIcon(Icons.close_rounded), findsNothing);
      await finger.up();
      await tester.pumpAndSettle();
      expect(game.lastPlacedCells, {(0, 3), (0, 4), (1, 3), (1, 4)});
      expect(game.board[2], 3);
    },
  );

  testWidgets('moving inside one cell and returning a piece reuse the board', (
    tester,
  ) async {
    final game = GameController(rng: Random(1));
    game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: game, settings: AppSettingsController()),
      ),
    );
    await tester.pumpAndSettle();
    final boardFinder = find.byType(BoardView);
    final rect = tester.getRect(boardFinder);
    final cell = rect.width / 8;
    final pieces = find.byType(PieceCells);
    final finger = await tester.startGesture(tester.getCenter(pieces.first));
    await finger.moveTo(
      rect.topLeft + Offset(1.5 * cell, 2 * cell + dragLift(tester)),
    );
    await tester.pump();
    final board = tester.widget<BoardView>(boardFinder);
    expect(board.preview?.cells, {(1, 1)});
    final start = tester.getCenter(pieces.last);
    for (var i = 1; i <= 5; i++) {
      await finger.moveBy(const Offset(1, 0));
      await tester.pump();
      expect(tester.widget(boardFinder), same(board));
      expect(tester.getCenter(pieces.last), start + Offset(i.toDouble(), 0));
    }
    await finger.moveBy(Offset(cell, 0));
    await tester.pump();
    expect(tester.widget<BoardView>(boardFinder).preview?.cells, {(1, 2)});
    await finger.cancel();
    await tester.pump();
    final returning = tester.widget<BoardView>(boardFinder);
    expect(returning.preview, isNull);
    final previous = tester.getCenter(pieces.last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget(boardFinder), same(returning));
    expect(tester.getCenter(pieces.last), isNot(previous));
    await tester.pumpAndSettle();
    expect(pieces, findsNWidgets(3));
    expect(game.piecesPlaced, 0);
  });

  testWidgets(
    'short phones keep a usable board with large text in all languages',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final locale in const [
        Locale('fr'),
        Locale('de'),
        Locale('pt', 'BR'),
        Locale('pt'),
        Locale('ru'),
        Locale('en'),
        Locale('es'),
      ]) {
        final game = GameController(rng: Random(1))
          ..score = 123456
          ..best = 765432;
        game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
        await tester.pumpWidget(
          localizedApp(
            locale: locale,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 480),
                textScaler: TextScaler.linear(1.8),
                padding: EdgeInsets.only(top: 24, bottom: 16),
              ),
              child: GameScreen(
                key: ValueKey(locale),
                controller: game,
                settings: AppSettingsController(),
                onMenu: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$locale');
        final board = tester.getRect(find.byType(BoardView));
        expect(
          board.width,
          greaterThanOrEqualTo(216),
          reason: '$locale $board',
        );
        expect(
          board.top,
          greaterThanOrEqualTo(
            tester.getBottomLeft(find.byType(OutlinedButton)).dy,
          ),
        );
        expect(
          tester.getTopLeft(find.byType(PieceCells).first).dy,
          greaterThan(board.bottom),
        );
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(PieceCells).first),
        );
        await finger.moveTo(
          board.bottomRight + Offset(-board.width / 16, dragLift(tester)),
        );
        await finger.up();
        await tester.pumpAndSettle();
        expect(game.lastPlacedCells, {(7, 7)}, reason: '$locale');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets(
    'a narrow window stacks long scores and reserves room for points',
    (tester) async {
      tester.view.physicalSize = const Size(240, 320);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(1))
        ..score = 12345
        ..best = 18450;
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: game,
            settings: AppSettingsController(),
            onMenu: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text('12345')).dy,
        lessThan(tester.getCenter(find.text('18450')).dy),
      );
      expect(find.bySemanticsLabel('Счёт: 12345'), findsOneWidget);
      expect(find.bySemanticsLabel('Рекорд: 18450'), findsOneWidget);
      final board = tester.getRect(find.byType(BoardView));
      final piece = await tester.startGesture(
        tester.getCenter(find.byType(PieceCells).first),
      );
      await piece.moveTo(board.center);
      await piece.up();
      await tester.pumpAndSettle();
      expect(find.text('+1'), findsOneWidget);
      expect(tester.getRect(find.byType(BoardView)), board);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'a longer score does not move the board or tray on a short screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(1));
      await game.newGame();
      game.score = game.best = 99;
      game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(
            controller: game,
            settings: AppSettingsController(),
            onMenu: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(BoardView));
      final tray = tester.getCenter(find.byType(PieceCells).last);
      expect(game.place(0, 0, 0), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('100'), findsNWidgets(2));
      expect(tester.getRect(find.byType(BoardView)), board);
      expect(tester.getCenter(find.byType(PieceCells).last), tray);
    },
  );

  testWidgets('combo feedback does not cover controls or shift the board', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = GameController(rng: Random(1));
    await game.newGame();
    game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
    game.board.fillRange(1, 8, 2);
    game.streak = 1;
    final settings = AppSettingsController();
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: game, settings: settings, onMenu: () {}),
      ),
    );
    await tester.pumpAndSettle();
    final board = tester.getRect(find.byType(BoardView));
    final cell = board.width / 8;
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PieceCells).first),
    );
    await finger.moveTo(
      board.topLeft + Offset(cell / 2, cell + dragLift(tester)),
    );
    await tester.pump();
    expect(find.text('+21'), findsOneWidget);
    expect(find.text('Комбо ×2'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(game.score, 0);
    expect(game.streak, 1);
    await settings.setPreviewLinesEnabled(false);
    await tester.pump();
    expect(find.text('+21'), findsNothing);
    final hidden = tester.widget<BoardView>(find.byType(BoardView)).preview!;
    expect(hidden.valid, isTrue);
    expect(hidden.cells, {(0, 0)});
    expect(hidden.linesToClear, 0);
    await settings.setPreviewLinesEnabled(true);
    await tester.pump();
    expect(find.text('+21'), findsOneWidget);
    await finger.moveBy(Offset(cell, 0));
    await tester.pump();
    expect(find.text('+21'), findsNothing);
    await finger.moveBy(Offset(-cell, 0));
    await tester.pump();
    expect(find.text('+21'), findsOneWidget);
    await settings.setPreviewLinesEnabled(false);
    await tester.pump();
    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getCenter(find.text('+21')).dy,
      closeTo(board.top + cell / 2, cell / 2),
    );
    expect(tester.getRect(find.byType(BoardView)), board);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility_outlined), findsNothing);
    expect(game.score, 21);
    expect(game.lastClearedRows, {0});
    expect(find.text('+21'), findsOneWidget);
    final combo = find.text('Комбо ×2');
    expect(
      tester.getBottomLeft(combo).dy,
      lessThan(tester.getTopLeft(find.text('В меню')).dy),
    );
    expect(tester.getRect(find.byType(BoardView)), board);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(combo, findsNothing);
    expect(tester.getRect(find.byType(BoardView)), board);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a small tile can be grabbed just outside its artwork', (
    tester,
  ) async {
    final game = GameController(rng: Random(1));
    await game.newGame();
    game.tray[0] = TrayPiece(PieceCatalog.byId('E01'), 0);
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: game, settings: AppSettingsController()),
      ),
    );
    await tester.pumpAndSettle();
    final tile = tester.getRect(find.byType(PieceCells).first);
    expect(tile.size, const Size.square(34));
    final board = tester.getRect(find.byType(BoardView));
    final cell = board.width / 8;
    final finger = await tester.startGesture(tile.center + const Offset(23, 0));
    await finger.moveBy(const Offset(0, -40));
    await finger.moveTo(
      board.topLeft + Offset(1.5 * cell, 2 * cell + dragLift(tester)),
    );
    await finger.up();
    await tester.pumpAndSettle();
    expect(game.lastPlacedCells, {(1, 1)});
    expect(game.tray.first, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a touch on the old tray cannot place an unseen replacement', (
    tester,
  ) async {
    final game = GameController(rng: Random(1));
    await game.newGame();
    game.tray = [TrayPiece(PieceCatalog.byId('E01'), 0), null, null];
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: game, settings: AppSettingsController()),
      ),
    );
    await tester.pumpAndSettle();
    final slot = tester.getCenter(find.byType(PieceCells));
    final board = tester.getRect(find.byType(BoardView));
    final cell = board.width / 8;
    final lift = dragLift(tester);
    final first = await tester.startGesture(slot);
    await first.moveTo(board.topLeft + Offset(cell / 2, cell + lift));
    await first.up();
    expect(game.piecesPlaced, 1);
    final next = game.tray.first!;
    final target =
        board.topLeft +
        Offset(
          (2 + next.def.width / 2) * cell,
          (2 + next.def.height) * cell + lift,
        );
    // Both touches reach the same hit target before a new frame is drawn.
    final stale = await tester.startGesture(slot);
    await tester.pump();
    await stale.moveTo(target);
    await stale.up();
    await tester.pumpAndSettle();
    expect(game.piecesPlaced, 1);
    expect(game.tray.first, same(next));
    final fresh = await tester.startGesture(slot);
    await fresh.moveTo(target);
    await fresh.up();
    await tester.pumpAndSettle();
    expect(game.piecesPlaced, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final secondSlot in [0, 1]) {
    testWidgets('a second finger on slot $secondSlot cannot take over a drag', (
      tester,
    ) async {
      final game = GameController(rng: Random(1));
      await game.newGame();
      game.tray = [
        TrayPiece(PieceCatalog.byId('E01'), 0),
        TrayPiece(PieceCatalog.byId('E02'), 1),
        TrayPiece(PieceCatalog.byId('E06'), 2),
      ];
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.pumpAndSettle();
      final board = tester.getRect(find.byType(BoardView));
      final cell = board.width / 8;
      final slots = find.byType(PieceCells);
      Future<TestGesture> drag(int slot, int pointer, Offset target) async {
        final finger = await tester.startGesture(
          tester.getCenter(slots.at(slot)),
          pointer: pointer,
        );
        await finger.moveBy(const Offset(0, -40));
        await finger.moveTo(
          board.topLeft + target + Offset(0, dragLift(tester)),
        );
        await tester.pump();
        return finger;
      }

      final first = await drag(0, 1, Offset(1.5 * cell, 2 * cell));
      final second = await drag(secondSlot, 2, Offset(6 * cell, 6 * cell));
      final preview = tester.widget<BoardView>(find.byType(BoardView)).preview;
      expect(preview?.cells, {(1, 1)});
      await first.up();
      await tester.pump();
      expect(game.lastPlacedCells, {(1, 1)});
      expect(game.tray.first, isNull);
      expect(game.tray[1]?.def.id, 'E02');
      await second.up();
      await tester.pumpAndSettle();
      expect(game.piecesPlaced, 1);
      expect(game.score, 1);

      // The next drag must also survive the other finger lifting first.
      final next = await drag(0, 3, Offset(3 * cell, 4 * cell));
      final extra = await drag(1, 4, Offset(6 * cell, 6 * cell));
      await extra.up();
      await tester.pump();
      expect(game.piecesPlaced, 1);
      await next.up();
      await tester.pumpAndSettle();
      expect(game.lastPlacedCells, {(3, 2), (3, 3)});
      expect(game.piecesPlaced, 2);
      expect(game.score, 3);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'a record trophy appears only above the previous best and never shifts play',
    (tester) async {
      final game = GameController(rng: Random(1))..best = 1;
      await game.newGame();
      game.tray = [
        for (var i = 0; i < 3; i++) TrayPiece(PieceCatalog.byId('E01'), i),
      ];
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.pumpAndSettle();
      final trophy = find.byIcon(Icons.emoji_events_rounded);
      final board = tester.getRect(find.byType(BoardView));
      expect(trophy, findsNothing);
      expect(game.place(0, 0, 0), isTrue);
      await tester.pumpAndSettle();
      expect(trophy, findsNothing);
      expect(game.place(1, 1, 1), isTrue);
      await tester.pump();
      expect(find.byKey(const ValueKey('record-pulse')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(trophy, findsOneWidget);
      expect(find.bySemanticsLabel('Новый рекорд! 2'), findsOneWidget);
      expect(tester.getRect(find.byType(BoardView)), board);
      await game.newGame();
      await tester.pumpAndSettle();
      expect(trophy, findsNothing);
      expect(game.best, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('shows score, best, restart and board', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(
          controller: GameController(rng: Random(1)),
          settings: AppSettingsController(),
        ),
      ),
    );
    expect(find.text('Счёт'), findsOneWidget);
    expect(find.text('Рекорд'), findsOneWidget);
    expect(find.text('Заново'), findsOneWidget);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('short invalid drag returns piece without errors', (
    tester,
  ) async {
    final c = GameController(rng: Random(1));
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: c, settings: AppSettingsController()),
      ),
    );
    await tester.pumpAndSettle();
    final trayPieces = find.byType(PieceCells);
    expect(trayPieces, findsWidgets);
    // Start the pan on a filled cell of the first tray piece.
    final piece = tester.widget<PieceCells>(trayPieces.first);
    final (row, col) = piece.def.cells.first;
    final filledCell =
        tester.getTopLeft(trayPieces.first) +
        Offset((col + 0.5) * piece.cellSize, (row + 0.5) * piece.cellSize);
    // Tiny pan: not a valid placement (ghost stays near tray), so the
    // piece must animate back and remain in the tray.
    await tester.dragFrom(filledCell, const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.tray.whereType<Object>().length, 3);
  });
}
