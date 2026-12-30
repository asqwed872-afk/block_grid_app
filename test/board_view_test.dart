import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/piece_catalog.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Color _colorOf(WidgetTester tester, Key key) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: find.byKey(key), matching: find.byType(DecoratedBox)),
  );
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  testWidgets('tray artwork draws only the occupied cells of every shape', (
    tester,
  ) async {
    for (final def in [
      ...PieceCatalog.easy,
      ...PieceCatalog.medium,
      ...PieceCatalog.hard,
    ]) {
      await tester.pumpWidget(
        Theme(
          data: ThemeData.dark(),
          child: Center(
            child: PieceCells(def: def, cellSize: 20, colorIndex: 2),
          ),
        ),
      );
      final piece = find.byType(PieceCells);
      expect(tester.getSize(piece), Size(def.width * 20, def.height * 20));
      final pattern = paints;
      for (final (row, col) in def.cells) {
        pattern.rrect(
          rrect: RRect.fromRectAndRadius(
            Rect.fromLTWH(col * 20 + 1.5, row * 20 + 1.5, 17, 17),
            Radius.circular(20 * 0.18),
          ),
          color: pieceColors[2],
        );
      }
      expect(piece, pattern, reason: def.id);
      expect(
        piece,
        paintsExactlyCountTimes(#drawRRect, def.cellCount),
        reason: def.id,
      );
    }
  });

  test('all six block boundaries contrast with empty cells in both themes', () {
    for (final palette in [BoardPalette.light, BoardPalette.dark]) {
      expect(palette.pieces.toSet(), hasLength(6));
      final empty = palette.empty.computeLuminance() + 0.05;
      final surface = palette.surface.computeLuminance() + 0.05;
      expect(palette.surface.a, 1);
      expect(
        surface > empty ? surface / empty : empty / surface,
        greaterThanOrEqualTo(1.4),
      );
      for (var i = 0; i < palette.pieces.length; i++) {
        final color = palette.edge(i) ?? palette.piece(i);
        final filled = color.computeLuminance() + 0.05;
        final ratio = filled > empty ? filled / empty : empty / filled;
        expect(
          ratio,
          greaterThanOrEqualTo(3),
          reason: '$color on ${palette.empty}',
        );
      }
    }
  });

  test(
    'light tile faces stay at least as bright as their dark theme peers',
    () {
      for (var i = 0; i < pieceColors.length; i++) {
        expect(
          BoardPalette.light.piece(i).computeLuminance(),
          greaterThanOrEqualTo(BoardPalette.dark.piece(i).computeLuminance()),
          reason: 'Color index $i',
        );
      }
    },
  );

  testWidgets('light board and tray draw the same bright tile and rim', (
    tester,
  ) async {
    const palette = BoardPalette.light;
    final board = List.filled(64, -1)..[0] = 2;
    await tester.pumpWidget(
      Theme(
        data: ThemeData.light(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              BoardView(board: board, size: 320, preview: null),
              PieceCells(
                def: PieceCatalog.byId('E01'),
                cellSize: 40,
                colorIndex: 2,
              ),
            ],
          ),
        ),
      ),
    );
    final tile = RRect.fromRectAndRadius(
      const Rect.fromLTWH(1.5, 1.5, 37, 37),
      Radius.circular(40 * 0.18),
    );
    final tiles = find.byKey(const ValueKey('board-tiles'));
    for (final widget in [tiles, find.byType(PieceCells)]) {
      final pattern = paints;
      if (widget == tiles) pattern.rrect(color: palette.surface);
      expect(
        widget,
        pattern
          ..rrect(rrect: tile, color: palette.edge(2)!)
          ..rrect(rrect: tile.deflate(37 * 0.035), color: palette.piece(2)),
      );
    }
  });

  testWidgets(
    'base tiles repaint for moves and themes but not a drag preview',
    (tester) async {
      final board = List.filled(64, -1);
      Future<CustomPainter> draw({
        PlacementPreview? preview,
        bool dark = false,
      }) async {
        await tester.pumpWidget(
          Theme(
            data: dark ? ThemeData.dark() : ThemeData.light(),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: BoardView(board: board, size: 320, preview: preview),
              ),
            ),
          ),
        );
        return tester
            .widget<CustomPaint>(find.byKey(const ValueKey('board-tiles')))
            .painter!;
      }

      final initial = await draw();
      expect(
        find.byKey(const ValueKey('board-tiles')),
        paints..rrect(
          rrect: RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 320, 320),
            Radius.circular(40 * 0.18 + 1.5),
          ),
          color: BoardPalette.light.surface,
        ),
      );
      final drag = await draw(
        preview: const PlacementPreview(
          valid: true,
          anchorRow: 0,
          anchorCol: 0,
          cells: {(0, 0)},
        ),
      );
      expect(drag.shouldRepaint(initial), isFalse);
      board[0] = 2;
      final after = await draw();
      expect(after.shouldRepaint(drag), isTrue);
      final night = await draw(dark: true);
      expect(night.shouldRepaint(after), isTrue);
      board[0] = -1;
      expect((await draw(dark: true)).shouldRepaint(night), isTrue);
    },
  );

  testWidgets('only occupied cells get a collision mark without animations', (
    tester,
  ) async {
    final board = List.filled(64, -1)..[2] = 3;
    const preview = PlacementPreview(
      valid: false,
      anchorRow: 0,
      anchorCol: 2,
      cells: {(0, 2), (0, 3)},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoardView(
            board: board,
            size: 320,
            preview: preview,
            animationsEnabled: false,
            previewLinesEnabled: false,
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(
      tester.getCenter(find.byIcon(Icons.close_rounded)),
      tester.getCenter(find.byKey(const ValueKey('preview-piece-0-2'))),
    );
  });

  testWidgets('preview highlights entire would-clear row and column', (
    tester,
  ) async {
    // Row 1 missing (1,0), column 0 missing (1,0): placing one cell clears both.
    final board = List.filled(64, -1);
    for (var c = 1; c < 8; c++) {
      board[1 * 8 + c] = 1;
    }
    for (var r = 0; r < 8; r++) {
      if (r != 1) board[r * 8] = 2;
    }
    const preview = PlacementPreview(
      valid: true,
      anchorRow: 1,
      anchorCol: 0,
      cells: {(1, 0)},
      rowsToClear: {1},
      colsToClear: {0},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoardView(board: board, size: 320, preview: preview),
        ),
      ),
    );

    final lines = find.byKey(const ValueKey('preview-lines'));
    const lineColor = Color(0x66FFF59D);
    final pattern = paints;
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < (r == 1 ? 8 : 1); c++) {
        pattern.rrect(
          rrect: RRect.fromRectAndRadius(
            Rect.fromLTWH(c * 40 + 1.5, r * 40 + 1.5, 37, 37),
            Radius.circular(40 * 0.18),
          ),
          color: lineColor,
        );
      }
    }
    expect(lines, pattern);
    expect(lines, paintsExactlyCountTimes(#drawRRect, 15));
    final pieceColor = _colorOf(tester, const ValueKey('preview-piece-1-0'));
    expect(pieceColor, const Color(0xFFFFF59D));
    expect(pieceColor.a, greaterThan(lineColor.a));
  });

  testWidgets('disabled line preview keeps piece validity preview', (
    tester,
  ) async {
    final board = List.filled(64, -1);
    const preview = PlacementPreview(
      valid: true,
      anchorRow: 1,
      anchorCol: 0,
      cells: {(1, 0)},
      rowsToClear: {1},
      colsToClear: {0},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoardView(
            board: board,
            size: 320,
            preview: preview,
            previewLinesEnabled: false,
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('preview-lines')), findsNothing);
    expect(find.byKey(const ValueKey('preview-piece-1-0')), findsOneWidget);
    expect(
      _colorOf(tester, const ValueKey('preview-piece-1-0')),
      const Color(0xFFFFF59D),
    );
  });

  testWidgets('disabled hints never change the supplied piece color', (
    tester,
  ) async {
    for (final clears in [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BoardView(
              board: List.filled(64, -1),
              size: 320,
              preview: PlacementPreview(
                valid: true,
                anchorRow: 1,
                anchorCol: 0,
                cells: const {(1, 0)},
                rowsToClear: clears ? const {1} : const {},
              ),
              previewColor: pieceColors[3],
              previewLinesEnabled: false,
            ),
          ),
        ),
      );
      expect(
        _colorOf(tester, const ValueKey('preview-piece-1-0')),
        pieceColors[3],
      );
    }
  });

  testWidgets('disabled animations renders static cells without tweens', (
    tester,
  ) async {
    final board = List.filled(64, -1);
    board[8] = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoardView(
            board: board,
            size: 320,
            preview: null,
            placedCells: const {(1, 0)},
            clearedRows: const {1},
            clearedCols: const {0},
            animationsEnabled: false,
          ),
        ),
      ),
    );
    expect(
      find.byWidgetPredicate((w) => w is TweenAnimationBuilder),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('line-flash')), findsNothing);
  });

  testWidgets(
    'a double clear uses a single brief animation and yields to a new drag',
    (tester) async {
      Widget frame({PlacementPreview? preview, int move = 1}) => MaterialApp(
        home: Scaffold(
          body: BoardView(
            board: List.filled(64, -1),
            size: 320,
            preview: preview,
            placementSeq: move,
            clearedRows: const {3},
            clearedCols: const {4},
            placedCells: const {(3, 4)},
          ),
        ),
      );
      final flash = find.byKey(const ValueKey('line-flash'));
      await tester.pumpWidget(frame());
      expect(flash, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      expect(flash, findsOneWidget);
      await tester.pumpWidget(
        frame(
          preview: const PlacementPreview(
            valid: true,
            anchorRow: 3,
            anchorCol: 4,
            cells: {(3, 4)},
          ),
        ),
      );
      expect(flash, findsNothing);
      expect(find.byKey(const ValueKey('preview-piece-3-4')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(frame());
      expect(flash, findsNothing);
      await tester.pumpWidget(frame(move: 2));
      expect(flash, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(flash, findsNothing);
    },
  );

  testWidgets('invalid preview shows no line highlight', (tester) async {
    final board = List.filled(64, -1);
    const preview = PlacementPreview(
      valid: false,
      anchorRow: 0,
      anchorCol: 0,
      cells: {(0, 0)},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoardView(board: board, size: 320, preview: preview),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('preview-lines')), findsNothing);
    expect(find.byKey(const ValueKey('preview-piece-0-0')), findsOneWidget);
  });
}
