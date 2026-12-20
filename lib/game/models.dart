enum PieceClass { easy, medium, hard }

/// (row, col) relative to the piece anchor.
typedef Cell = (int, int);

class PieceDef {
  final String id;
  final PieceClass cls;
  final List<Cell> cells;
  const PieceDef(this.id, this.cls, this.cells);

  int get cellCount => cells.length;

  int get _maxRow => cells.fold(0, (m, c) => c.$1 > m ? c.$1 : m);
  int get _maxCol => cells.fold(0, (m, c) => c.$2 > m ? c.$2 : m);
  int get height => _maxRow + 1;
  int get width => _maxCol + 1;

  bool hasCell(int row, int col) => cells.contains((row, col));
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
