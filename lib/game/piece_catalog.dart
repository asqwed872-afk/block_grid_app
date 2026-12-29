import 'models.dart';

/// Original shape catalog from the spec (§3), encoded as coordinate sets.
class PieceCatalog {
  static PieceDef _def(String id, PieceClass cls, List<String> grid) {
    final cells = <Cell>[];
    for (var r = 0; r < grid.length; r++) {
      for (var c = 0; c < grid[r].length; c++) {
        if (grid[r][c] == 'X') cells.add((r, c));
      }
    }
    return PieceDef(id, cls, cells);
  }

  static final List<PieceDef> easy = [
    _def('E01', PieceClass.easy, ['X']),
    _def('E02', PieceClass.easy, ['XX']),
    _def('E03', PieceClass.easy, ['X', 'X']),
    _def('E04', PieceClass.easy, ['XXX']),
    _def('E05', PieceClass.easy, ['X', 'X', 'X']),
    _def('E06', PieceClass.easy, ['XX', 'XX']),
    _def('E07', PieceClass.easy, ['X.', 'XX']),
    _def('E08', PieceClass.easy, ['.X', 'XX']),
    _def('E09', PieceClass.easy, ['XX', 'X.']),
    _def('E10', PieceClass.easy, ['XX', '.X']),
  ];

  static final List<PieceDef> medium = [
    _def('M01', PieceClass.medium, ['XXXX']),
    _def('M02', PieceClass.medium, ['X', 'X', 'X', 'X']),
    _def('M03', PieceClass.medium, ['XX', 'XX', 'XX']),
    _def('M04', PieceClass.medium, ['XXX', 'XXX']),
    _def('M05', PieceClass.medium, ['XXX', '.X.']),
    _def('M06', PieceClass.medium, ['.X.', 'XXX']),
    _def('M07', PieceClass.medium, ['.X', 'XX', '.X']),
    _def('M08', PieceClass.medium, ['X.', 'XX', 'X.']),
    _def('M09', PieceClass.medium, ['XXX', 'X..']),
    _def('M10', PieceClass.medium, ['XXX', '..X']),
    _def('M11', PieceClass.medium, ['X..', 'XXX']),
    _def('M12', PieceClass.medium, ['..X', 'XXX']),
    _def('M13', PieceClass.medium, ['XX.', '.XX']),
    _def('M14', PieceClass.medium, ['.XX', 'XX.']),
  ];

  static final List<PieceDef> hard = [
    _def('H01', PieceClass.hard, ['XXXXX']),
    _def('H02', PieceClass.hard, ['X', 'X', 'X', 'X', 'X']),
    _def('H03', PieceClass.hard, ['XXX', 'XXX', 'XXX']),
    _def('H04', PieceClass.hard, ['.X.', 'XXX', '.X.']),
    _def('H05', PieceClass.hard, ['X..', 'X..', 'XXX']),
    _def('H06', PieceClass.hard, ['..X', '..X', 'XXX']),
    _def('H07', PieceClass.hard, ['XXX', 'X..', 'X..']),
    _def('H08', PieceClass.hard, ['XXX', '..X', '..X']),
    _def('H09', PieceClass.hard, ['XXXX', '.X..']),
    _def('H10', PieceClass.hard, ['XXX', 'X.X', 'XXX']),
  ];

  static List<PieceDef> byClass(PieceClass cls) => switch (cls) {
    PieceClass.easy => easy,
    PieceClass.medium => medium,
    PieceClass.hard => hard,
  };

  static final _byId = {
    for (final def in [...easy, ...medium, ...hard]) def.id: def,
  };

  static PieceDef? findById(String id) => _byId[id];

  static PieceDef byId(String id) =>
      findById(id) ?? (throw ArgumentError('unknown piece id: $id'));
}
