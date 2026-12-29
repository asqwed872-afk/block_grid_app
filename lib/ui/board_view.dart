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
    return Opacity(
      opacity: opacity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < def.height; r++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var c = 0; c < def.width; c++)
                  Container(
                    width: cellSize - 3,
                    height: cellSize - 3,
                    margin: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: def.hasCell(r, c)
                          ? pieceColors[colorIndex % pieceColors.length]
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(cellSize * 0.18),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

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
    final clearRows = preview?.rowsToClear ?? const <int>{};
    final clearCols = preview?.colsToClear ?? const <int>{};
    final valid = preview?.valid ?? false;
    final emptyCellColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF263238)
        : const Color(0xFFD5DDE4);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          for (var r = 0; r < 8; r++)
            for (var c = 0; c < 8; c++)
              Positioned(
                left: c * cell,
                top: r * cell,
                width: cell,
                height: cell,
                child: _boardCell(r, c, cell, emptyCellColor),
              ),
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
          if (previewLinesEnabled &&
              preview != null &&
              valid &&
              (clearRows.isNotEmpty || clearCols.isNotEmpty))
            for (var r = 0; r < 8; r++)
              for (var c = 0; c < 8; c++)
                if (clearRows.contains(r) || clearCols.contains(c))
                  Positioned(
                    key: ValueKey('preview-line-$r-$c'),
                    left: c * cell,
                    top: r * cell,
                    width: cell,
                    height: cell,
                    child: Padding(
                      padding: const EdgeInsets.all(1.5),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0x66FFF59D),
                          borderRadius: BorderRadius.circular(cell * 0.18),
                        ),
                      ),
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
                            ? const Color(0xFFFFF59D)
                            : (valid
                                  ? previewColor ?? const Color(0xAA69F0AE)
                                  : const Color(0xAAFF5252)),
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

  Widget _boardCell(int r, int c, double cell, Color emptyCellColor) {
    final filled = board[r * 8 + c] != -1;
    final box = Padding(
      padding: const EdgeInsets.all(1.5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: filled
              ? pieceColors[board[r * 8 + c] % pieceColors.length]
              : emptyCellColor,
          borderRadius: BorderRadius.circular(cell * 0.18),
        ),
      ),
    );
    if (!animationsEnabled || !filled || !placedCells.contains((r, c))) {
      return box;
    }
    // Subtle placement pop: 0.85 -> 1.0 in 150 ms, no bounce.
    return TweenAnimationBuilder<double>(
      key: ValueKey('pop-$placementSeq-$r-$c'),
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: box,
    );
  }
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
