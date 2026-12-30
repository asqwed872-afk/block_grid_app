import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import '../game/models.dart';

const pieceColors = <Color>[
  Color(0xFF4CAF93),
  Color(0xFF5B8DEF),
  Color(0xFFE8B04B),
  Color(0xFFEF6A5B),
  Color(0xFF9B7EDE),
  Color(0xFF46B8C9),
];

/// Keep saved color indices stable while matching the contrast of the board.
class BoardPalette {
  const BoardPalette._(this.surface, this.empty, this.pieces, {this.edges});
  final Color surface;
  final Color empty;
  final List<Color> pieces;
  final List<Color>? edges;
  static const dark = BoardPalette._(
    Color(0xFF101C24),
    Color(0xFF30404C),
    pieceColors,
  );
  static const light = BoardPalette._(
    Colors.white,
    Color(0xFFCFD9E3),
    [
      Color(0xFF35B899),
      Color(0xFF6395FA),
      Color(0xFFFFB642),
      Color(0xFFFF7365),
      Color(0xFFA685EC),
      Color(0xFF38BAD6),
    ],
    // Keep contrast at the tile boundary without darkening its entire face.
    edges: [
      Color(0xFF168269),
      Color(0xFF356DCB),
      Color(0xFFAB6900),
      Color(0xFFC74839),
      Color(0xFF8052C3),
      Color(0xFF098399),
    ],
  );
  static BoardPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  Color piece(int index) => pieces[index % pieces.length];

  Color? edge(int index) => edges?[index % pieces.length];
}

/// Renders a piece shape at a given cell size.
class PieceCells extends StatelessWidget {
  final PieceDef def;
  final double cellSize;
  final int colorIndex;
  final double opacity;

  const PieceCells({
    super.key,
    required this.def,
    required this.cellSize,
    required this.colorIndex,
    this.opacity = 1,
  });

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return Opacity(
      opacity: opacity,
      child: CustomPaint(
        size: Size(def.width * cellSize, def.height * cellSize),
        painter: _PiecePainter(def, cellSize, palette, colorIndex),
      ),
    );
  }
}

// A moving piece needs one layout box, even for shapes with holes.
class _PiecePainter extends CustomPainter {
  const _PiecePainter(this.def, this.cell, this.palette, this.colorIndex);

  final PieceDef def;
  final double cell;
  final BoardPalette palette;
  final int colorIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (cell <= 3) return;
    final paint = Paint();
    for (final (row, col) in def.cells) {
      _paintTile(canvas, paint, _tileRect(row, col, cell), palette, colorIndex);
    }
  }

  @override
  bool shouldRepaint(_PiecePainter oldDelegate) =>
      def != oldDelegate.def ||
      cell != oldDelegate.cell ||
      palette != oldDelegate.palette ||
      colorIndex != oldDelegate.colorIndex;
}

void _paintTile(
  Canvas canvas,
  Paint brush,
  RRect tile,
  BoardPalette palette,
  int value,
) {
  final edge = value < 0 ? null : palette.edge(value);
  if (edge != null) {
    canvas.drawRRect(tile, brush..color = edge);
    tile = tile.deflate((tile.width * 0.035).clamp(0.0, 1.5));
  }
  brush.color = value < 0 ? palette.empty : palette.piece(value);
  canvas.drawRRect(tile, brush);
}

RRect _tileRect(int row, int col, double cell) => RRect.fromRectAndRadius(
  Rect.fromLTWH(col * cell + 1.5, row * cell + 1.5, cell - 3, cell - 3),
  Radius.circular(cell * 0.18),
);

/// The 8x8 board with drag preview highlighting.
class BoardView extends StatelessWidget {
  final List<int> board;
  final double size;
  final PlacementPreview? preview;
  final Color? previewColor;

  /// v2 animation inputs: cells of the last placement pop in, and
  /// cleared rows/cols flash then fade (keyed by [placementSeq]).
  final Set<Cell> placedCells;
  final Set<int> clearedRows;
  final Set<int> clearedCols;
  final int placementSeq;

  /// Settings: when false, animation inputs are rendered statically and the
  /// whole-line preview overlay is omitted (piece validity preview stays).
  final bool animationsEnabled;
  final bool previewLinesEnabled;

  const BoardView({
    super.key,
    required this.board,
    required this.size,
    required this.preview,
    this.previewColor,
    this.placedCells = const {},
    this.clearedRows = const {},
    this.clearedCols = const {},
    this.placementSeq = 0,
    this.animationsEnabled = true,
    this.previewLinesEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final cell = size / 8;
    final previewCells = preview?.cells ?? const <Cell>{};
    final valid = preview?.valid ?? false;
    final linePreview = previewLinesEnabled && valid ? preview : null;
    final clearRows = linePreview?.rowsToClear ?? const <int>{};
    final clearCols = linePreview?.colsToClear ?? const <int>{};
    // A standalone board may not have a tray color. Use the same fallback
    // for every valid anchor when hints are off, regardless of line clears.
    const highlight = Color(0xFFFFF59D);
    final validColor =
        previewColor ??
        (previewLinesEnabled ? const Color(0xAA69F0AE) : highlight);
    final palette = BoardPalette.of(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(child: RepaintBoundary(child: _tiles(palette))),
          // One short animation for all lines, including intersections.
          if (animationsEnabled &&
              (clearedRows.isNotEmpty || clearedCols.isNotEmpty))
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('clear-$placementSeq'),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 280),
                  builder: (context, t, _) {
                    if (t >= 1 || preview != null) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      key: const ValueKey('line-flash'),
                      painter: _ClearPainter(
                        t,
                        clearedRows,
                        clearedCols,
                        placedCells,
                      ),
                    );
                  },
                ),
              ),
            ),
          // Preview whole lines that would clear, under the piece cells.
          if (clearRows.isNotEmpty || clearCols.isNotEmpty)
            Positioned.fill(
              child: CustomPaint(
                key: const ValueKey('preview-lines'),
                painter: _LinePreviewPainter(clearRows, clearCols),
              ),
            ),
          if (preview != null)
            for (final (r, c) in previewCells)
              if (r >= 0 && r < 8 && c >= 0 && c < 8)
                Positioned(
                  key: ValueKey('preview-piece-$r-$c'),
                  left: c * cell,
                  top: r * cell,
                  width: cell,
                  height: cell,
                  child: Padding(
                    padding: const EdgeInsets.all(1.5),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: (clearRows.contains(r) || clearCols.contains(c))
                            ? highlight
                            : (valid ? validColor : const Color(0xAAFF5252)),
                        border: Border.all(
                          width: 2,
                          color: valid
                              ? (Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white
                                    : const Color(0xFF12574C))
                              : const Color(0xFF8A2024),
                        ),
                        borderRadius: BorderRadius.circular(cell * 0.18),
                      ),
                      child: !valid && board[r * 8 + c] != -1
                          ? Center(
                              child: Icon(
                                Icons.close_rounded,
                                size: cell * 0.75,
                                color: const Color(0xFF381215),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _tiles(BoardPalette palette) {
    // The controller mutates its board in place. Keep a snapshot so a move
    // can be distinguished from a preview change by the painter.
    final tiles = List<int>.of(board, growable: false);
    Widget frame(double scale) => CustomPaint(
      key: const ValueKey('board-tiles'),
      painter: _TilePainter(tiles, palette, placedCells, scale),
    );
    if (!animationsEnabled ||
        !placedCells.any((p) => tiles[p.$1 * 8 + p.$2] != -1)) {
      return frame(1);
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('pop-$placementSeq'),
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      builder: (_, scale, _) => frame(scale),
    );
  }
}

class _LinePreviewPainter extends CustomPainter {
  const _LinePreviewPainter(this.rows, this.cols);
  final Set<int> rows;
  final Set<int> cols;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    if (cell <= 3) return;
    final paint = Paint()..color = const Color(0x66FFF59D);
    // Intersections get the same translucent overlay as every other cell.
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (rows.contains(r) || cols.contains(c)) {
          canvas.drawRRect(_tileRect(r, c, cell), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LinePreviewPainter oldDelegate) =>
      !setEquals(rows, oldDelegate.rows) || !setEquals(cols, oldDelegate.cols);
}

class _TilePainter extends CustomPainter {
  const _TilePainter(this.tiles, this.palette, this.placed, this.scale);

  final List<int> tiles;
  final BoardPalette palette;
  final Set<Cell> placed;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    if (cell <= 3) return;
    // Keep the gaps visible even on photographs matching the empty cells.
    final brush = Paint()..color = palette.surface;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(cell * 0.18 + 1.5),
      ),
      brush,
    );
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final value = tiles[r * 8 + c];
        final factor = scale < 1 && value >= 0 && placed.contains((r, c))
            ? scale
            : 1.0;
        final extent = (cell - 3) * factor;
        final rect = Rect.fromCenter(
          center: Offset((c + 0.5) * cell, (r + 0.5) * cell),
          width: extent,
          height: extent,
        );
        _paintTile(
          canvas,
          brush,
          RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.18 * factor)),
          palette,
          value,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TilePainter oldDelegate) =>
      scale != oldDelegate.scale ||
      palette != oldDelegate.palette ||
      (scale < 1 && !setEquals(placed, oldDelegate.placed)) ||
      !listEquals(tiles, oldDelegate.tiles);
}

class _ClearPainter extends CustomPainter {
  const _ClearPainter(this.progress, this.rows, this.cols, this.placed);

  final double progress;
  final Set<int> rows;
  final Set<int> cols;
  final Set<Cell> placed;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    if (cell <= 3) return;
    final brush = Paint();
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (!rows.contains(r) && !cols.contains(c)) continue;
        // Start at the nearest newly placed cell and fade toward the edges.
        var distance = 7;
        for (final (pr, pc) in placed) {
          final steps = (r - pr).abs() + (c - pc).abs();
          if (steps < distance) distance = steps;
        }
        const delayPerCell = 0.045;
        const fadeDuration = 1 - 7 * delayPerCell;
        final phase = ((progress - distance * delayPerCell) / fadeDuration)
            .clamp(0.0, 1.0);
        if (phase == 1) continue;
        final extent = (cell - 3) * (1 - phase * phase);
        final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
        final rect = Rect.fromCenter(
          center: center,
          width: extent,
          height: extent,
        );
        final light = rows.contains(r) && cols.contains(c)
            ? Colors.white
            : const Color(0xFFFFE58A);
        brush.color = light.withValues(alpha: 0.95 * (1 - phase));
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(extent * 0.2)),
          brush,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ClearPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      rows != oldDelegate.rows ||
      cols != oldDelegate.cols ||
      placed != oldDelegate.placed;
}
