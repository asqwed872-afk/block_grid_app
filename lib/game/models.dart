enum PieceClass { easy, medium, hard }

/// (row, col) relative to the piece anchor.
typedef Cell = (int, int);

class PieceDef {
  final String id;
  final PieceClass cls;
  final List<Cell> cells;
  PieceDef(this.id, this.cls, List<Cell> cells)
    : cells = List.unmodifiable(cells);

  int get cellCount => cells.length;

  // Catalog shapes are shared across deals and pointer events.
  late final int height = cells.fold<int>(0, (m, c) => c.$1 > m ? c.$1 : m) + 1;
  late final int width = cells.fold<int>(0, (m, c) => c.$2 > m ? c.$2 : m) + 1;
}

/// A dealt piece in a tray slot; [colorIndex] is cosmetic only.
class TrayPiece {
  final PieceDef def;
  final int colorIndex;
  const TrayPiece(this.def, this.colorIndex);
}

/// Class probabilities as fractions (easy + medium + hard == 1).
class ClassProbabilities {
  final double easy;
  final double medium;
  final double hard;
  const ClassProbabilities({
    required this.easy,
    required this.medium,
    required this.hard,
  });

  static const neutral = ClassProbabilities(
    easy: 0.50,
    medium: 0.35,
    hard: 0.15,
  );
}
