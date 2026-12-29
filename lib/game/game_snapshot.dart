import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_config.dart';

class SavedTrayPiece {
  final String defId;
  final int colorIndex;

  const SavedTrayPiece(this.defId, this.colorIndex);

  Map<String, dynamic> toJson() => {'id': defId, 'color': colorIndex};

  factory SavedTrayPiece.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final color = json['color'];
    if (id is! String || color is! int || color < 0 || color > 5) {
      throw const FormatException('Invalid saved tray piece');
    }
    return SavedTrayPiece(id, color);
  }
}

class GameSnapshot {
  final List<int> board;
  final List<SavedTrayPiece?> tray;
  final int score;
  final int streak;
  final int dealtHandIndex;
  final int formShift;
  final bool struggle;
  final int windowPlacements;
  final int windowLines;
  final int elapsedSeconds;
  final int linesCleared;
  final int maxCombo;
  final int piecesPlaced;
  final bool beatBest;

  const GameSnapshot({
    required this.board,
    required this.tray,
    required this.score,
    required this.streak,
    required this.dealtHandIndex,
    required this.formShift,
    required this.struggle,
    required this.windowPlacements,
    required this.windowLines,
    required this.elapsedSeconds,
    required this.linesCleared,
    required this.maxCombo,
    required this.piecesPlaced,
    this.beatBest = false,
  });

  static int _requireInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! int || value < 0) {
      throw FormatException('Invalid snapshot field: $key');
    }
    return value;
  }

  Map<String, dynamic> toJson() => {
    'board': board,
    'tray': [for (final p in tray) p?.toJson()],
    'score': score,
    'streak': streak,
    'dealtHandIndex': dealtHandIndex,
    'formShift': formShift,
    'struggle': struggle,
    'windowPlacements': windowPlacements,
    'windowLines': windowLines,
    'elapsedSeconds': elapsedSeconds,
    'linesCleared': linesCleared,
    'maxCombo': maxCombo,
    'piecesPlaced': piecesPlaced,
    'beatBest': beatBest,
  };

  factory GameSnapshot.fromJson(Map<String, dynamic> json) {
    final rawBoard = json['board'];
    if (rawBoard is! List ||
        rawBoard.length != GameConfig.boardSize * GameConfig.boardSize ||
        rawBoard.any((v) => v is! int || v < -1 || v > 5)) {
      throw const FormatException('Invalid saved board');
    }
    final rawTray = json['tray'];
    if (rawTray is! List || rawTray.length != 3) {
      throw const FormatException('Invalid saved tray');
    }
    final tray = <SavedTrayPiece?>[];
    for (final entry in rawTray) {
      if (entry == null) {
        tray.add(null);
      } else if (entry is Map) {
        tray.add(SavedTrayPiece.fromJson(Map<String, dynamic>.from(entry)));
      } else {
        throw const FormatException('Invalid saved tray slot');
      }
    }
    final formShift = json['formShift'];
    final struggle = json['struggle'];
    if (formShift is! int || struggle is! bool) {
      throw const FormatException('Invalid saved adjuster');
    }
    return GameSnapshot(
      board: List<int>.from(rawBoard.cast<int>()),
      tray: tray,
      score: _requireInt(json, 'score'),
      streak: _requireInt(json, 'streak'),
      dealtHandIndex: _requireInt(json, 'dealtHandIndex'),
      formShift: formShift,
      struggle: struggle,
      windowPlacements: _requireInt(json, 'windowPlacements'),
      windowLines: _requireInt(json, 'windowLines'),
      elapsedSeconds: _requireInt(json, 'elapsedSeconds'),
      linesCleared: _requireInt(json, 'linesCleared'),
      maxCombo: _requireInt(json, 'maxCombo'),
      piecesPlaced: _requireInt(json, 'piecesPlaced'),
      beatBest: json['beatBest'] == true,
    );
  }
}

abstract class GameSnapshotStore {
  Future<GameSnapshot?> load();
  Future<void> save(GameSnapshot snapshot);
  Future<void> clear();
}

class SharedPrefsGameSnapshotStore implements GameSnapshotStore {
  @override
  Future<GameSnapshot?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.get(GameConfig.savedGameKey);
    if (raw is! String) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return GameSnapshot.fromJson(Map<String, dynamic>.from(decoded));
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> save(GameSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(
      GameConfig.savedGameKey,
      jsonEncode(snapshot.toJson()),
    )) {
      throw StateError('Could not write saved game');
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(GameConfig.savedGameKey)) {
      throw StateError('Could not remove saved game');
    }
  }
}
