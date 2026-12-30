import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'best_score_store.dart';
import 'difficulty_adjuster.dart';
import 'game_config.dart';
import 'game_snapshot.dart';
import 'models.dart';
import 'piece_catalog.dart';
import 'piece_generator.dart';
import 'player_stats.dart';
import 'scoring.dart';

/// Drag preview for a candidate anchor.
class PlacementPreview {
  final bool valid;
  final int anchorRow;
  final int anchorCol;

  /// Absolute cells the piece would occupy (may be off-board when [valid] is false).
  final Set<Cell> cells;

  /// Full rows/columns that would clear, omitted for validity-only previews.
  final Set<int> rowsToClear;
  final Set<int> colsToClear;

  const PlacementPreview({
    required this.valid,
    required this.anchorRow,
    required this.anchorCol,
    required this.cells,
    this.rowsToClear = const {},
    this.colsToClear = const {},
  });

  int get linesToClear => rowsToClear.length + colsToClear.length;
}

// A queued save may be replaced up to the moment the disk write starts.
class _QueuedSave {
  _QueuedSave(this.snapshot);
  GameSnapshot? snapshot;
}

class GameController extends ChangeNotifier {
  static const _n = GameConfig.boardSize;
  static const _colorCount = 6;

  final BestScoreStore? store;
  final PlayerStatsStore? statsStore;
  PlayerStats stats = const PlayerStats();
  bool statsSaveFailed = false;
  Future<void> _pendingStats = Future<void>.value();
  final GameSnapshotStore? gameStore;
  final Random _rng;
  final PieceGenerator _generator;
  final DifficultyAdjuster adjuster = DifficultyAdjuster(
    level: AdaptiveDifficulty.off,
  );
  Future<void> _pendingWrite = Future<void>.value();
  Future<void> _pendingBestWrite = Future<void>.value();
  _QueuedSave? _queuedSave;
  bool _lastWriteWasClear = false;
  bool _disposed = false;

  @override
  void dispose() {
    _runClock.stop();
    _disposed = true;
    super.dispose();
  }

  /// 64 cells, row-major; -1 = empty, otherwise a cosmetic color index.
  List<int> board = List.filled(_n * _n, -1);

  /// Three tray slots; null = already placed.
  List<TrayPiece?> tray = [null, null, null];

  int score = 0;
  int best = 0;
  bool _beatBest = false;
  bool get isNewRecord => _beatBest && score == best && score > 0;
  int streak = 0;
  int dealtHandIndex = 0;
  bool gameOver = false;
  bool hasActiveRun = false;
  bool hasSavedGame = false;
  bool saveFailed = false;
  bool bestSaveFailed = false;
  bool get canContinue => hasActiveRun && !gameOver;

  final Stopwatch _runClock;
  int _savedSeconds = 0;
  int get elapsedSeconds => _savedSeconds + _runClock.elapsed.inSeconds;
  set elapsedSeconds(int value) {
    _savedSeconds = value;
    _runClock.reset();
  }

  int linesCleared = 0;
  int maxCombo = 0;
  int piecesPlaced = 0;

  /// Last placement feedback for the score popup.
  int lastGained = 0;
  int lastMultiplier = 0;
  int lastLines = 0;

  /// Presentation-only state for animations (v2): bumped on each
  /// successful placement / tray deal so widgets can key animations.
  int placementSeq = 0;
  int traySeq = 0;
  Set<Cell> lastPlacedCells = const {};
  Set<int> lastClearedRows = const {};
  Set<int> lastClearedCols = const {};

  GameController({
    this.store,
    this.gameStore,
    this.statsStore,
    Random? rng,
    Stopwatch? runClock,
  }) : _runClock = runClock ?? Stopwatch(),
       _rng = rng ?? Random.secure(),
       _generator = PieceGenerator(rng ?? Random.secure()) {
    _dealTray();
  }

  void setDifficultyLevel(AdaptiveDifficulty level) {
    adjuster.setLevel(level);
  }

  // Keep fractions across pauses without a periodic wakeup or a UI rebuild.
  void setClockRunning(bool running) {
    if (running && hasActiveRun && !gameOver && !_disposed) {
      _runClock.start();
    } else {
      _runClock.stop();
    }
  }

  /// Advance a manually driven run without resetting a partial second.
  void tickSecond() {
    if (hasActiveRun && !gameOver && !_runClock.isRunning) _savedSeconds++;
  }

  GameSnapshot _toSnapshot() {
    return GameSnapshot(
      board: List<int>.from(board),
      tray: [
        for (final piece in tray)
          piece == null ? null : SavedTrayPiece(piece.def.id, piece.colorIndex),
      ],
      score: score,
      streak: streak,
      dealtHandIndex: dealtHandIndex,
      formShift: adjuster.formShift,
      struggle: adjuster.struggle,
      windowPlacements: adjuster.windowPlacements,
      windowLines: adjuster.windowLines,
      elapsedSeconds: elapsedSeconds,
      linesCleared: linesCleared,
      maxCombo: maxCombo,
      piecesPlaced: piecesPlaced,
      beatBest: isNewRecord,
    );
  }

  bool _restoreSnapshot(GameSnapshot snapshot) {
    if (snapshot.board.length != _n * _n || snapshot.tray.length != 3) {
      return false;
    }
    final restoredTray = <TrayPiece?>[];
    for (final saved in snapshot.tray) {
      if (saved == null) {
        restoredTray.add(null);
        continue;
      }
      final def = PieceCatalog.findById(saved.defId);
      if (def == null) return false;
      restoredTray.add(TrayPiece(def, saved.colorIndex));
    }
    if (restoredTray.every((p) => p == null)) return false;
    board = List<int>.from(snapshot.board);
    tray = restoredTray;
    score = snapshot.score;
    streak = snapshot.streak;
    dealtHandIndex = snapshot.dealtHandIndex;
    _runClock.stop();
    elapsedSeconds = snapshot.elapsedSeconds;
    linesCleared = snapshot.linesCleared;
    maxCombo = snapshot.maxCombo;
    piecesPlaced = snapshot.piecesPlaced;
    _beatBest = snapshot.beatBest;
    lastGained = 0;
    lastMultiplier = 0;
    lastLines = 0;
    lastPlacedCells = const {};
    lastClearedRows = const {};
    lastClearedCols = const {};
    gameOver = false;
    adjuster.restore(
      formShift: snapshot.formShift,
      struggle: snapshot.struggle,
      windowPlacements: snapshot.windowPlacements,
      windowLines: snapshot.windowLines,
    );
    return true;
  }

  Future<bool> loadSavedGame() async {
    final pending = _pendingWrite;
    await pending;
    if (_disposed || pending != _pendingWrite) return false;
    // Let startup distinguish a temporarily unavailable store from an empty one.
    final snapshot = await gameStore?.load();
    // A move or restart made during the read owns the newer position.
    if (_disposed || pending != _pendingWrite || snapshot == null) return false;
    // Unknown shapes may belong to another version. Only a recognized,
    // finished game should be erased automatically.
    if (!_restoreSnapshot(snapshot)) return false;
    _checkGameOver();
    if (gameOver) return _discardSavedRun();
    hasActiveRun = true;
    hasSavedGame = true;
    saveFailed = false;
    // The position and record are separate writes. A missing record may mean
    // the player reset it, so only repair a stale, positive score.
    if (_beatBest && best > 0 && score > best) {
      best = score;
      unawaited(_saveBest(best));
    }
    notifyListeners();
    return true;
  }

  Future<bool> _discardSavedRun() async {
    hasActiveRun = false;
    hasSavedGame = false;
    await _writeSnapshot(null);
    return false;
  }

  Future<void> loadStats() async {
    final pending = _pendingStats;
    await pending;
    if (_disposed || pending != _pendingStats || statsSaveFailed) return;
    final loaded = await statsStore?.load();
    if (!_disposed && pending == _pendingStats && loaded != null) {
      stats = loaded;
      notifyListeners();
    }
  }

  Future<void> _saveStats() {
    final target = statsStore;
    if (target == null) return _pendingStats;
    final totals = stats;
    _pendingStats = _pendingStats.then((_) async {
      var failed = false;
      try {
        await target.save(totals);
      } catch (_) {
        failed = true;
      }
      if (_disposed || totals != stats || failed == statsSaveFailed) return;
      statsSaveFailed = failed;
      notifyListeners();
    });
    return _pendingStats;
  }

  Future<void> _retryStats() async {
    final pending = _pendingStats;
    await pending;
    if (!_disposed && pending == _pendingStats && statsSaveFailed) {
      await _saveStats();
    }
  }

  Future<void> saveCurrentGame() async {
    await Future.wait([_saveRun(), _retryFailedBest(), _retryStats()]);
  }

  Future<void> _saveRun() {
    if (gameOver) return clearSavedGame();
    if (!hasActiveRun) return _pendingWrite;
    return _writeSnapshot(_toSnapshot());
  }

  Future<void> retrySave() async {
    await Future.wait([
      if (saveFailed) _lastWriteWasClear ? clearSavedGame() : _saveRun(),
      _retryFailedBest(),
      _retryStats(),
    ]);
  }

  // The app can pause while the record write is still in flight. Give it
  // one retry unless a newer record, reset or retry is already queued.
  Future<void> _retryFailedBest() async {
    final pending = _pendingBestWrite;
    await pending;
    if (!_disposed && pending == _pendingBestWrite && bestSaveFailed) {
      await _saveBest(best);
    }
  }

  Future<void> clearSavedGame() {
    final changed = hasSavedGame;
    hasSavedGame = false;
    final write = _writeSnapshot(null);
    if (changed) notifyListeners();
    return write;
  }

  // Capture the board at the move, then serialize writes so a slow save
  // cannot resurrect a run after a restart or game over.
  Future<void> _writeSnapshot(GameSnapshot? snapshot) {
    final target = gameStore;
    if (target == null) return _pendingWrite;
    _lastWriteWasClear = snapshot == null;
    final queued = _queuedSave;
    // Slow storage needs only the latest waiting position. Never replace
    // a queued clear with a new run: the previous game must be removed
    // even if the first save of the next game fails.
    if (queued != null && (queued.snapshot != null || snapshot == null)) {
      queued.snapshot = snapshot;
      return _pendingWrite;
    }
    final request = _queuedSave = _QueuedSave(snapshot);
    _pendingWrite = _pendingWrite.then((_) async {
      if (_queuedSave == request) _queuedSave = null;
      final position = request.snapshot;
      var failed = false;
      try {
        if (position == null) {
          await target.clear();
        } else {
          await target.save(position);
        }
      } catch (_) {
        failed = true;
      }
      // Only the latest request can report a result for the current run.
      if (_disposed || _queuedSave != null) return;
      final saved = !failed && position != null;
      if (saveFailed == failed && hasSavedGame == saved) return;
      saveFailed = failed;
      hasSavedGame = saved;
      notifyListeners();
    });
    return _pendingWrite;
  }

  Future<void> newGame() => restart();

  Future<void> loadBest() async {
    final pending = _pendingBestWrite;
    await pending;
    if (_disposed || pending != _pendingBestWrite) return;
    final loaded = await store?.load() ?? 0;
    if (_disposed || pending != _pendingBestWrite) return;
    if (loaded > best) best = loaded;
    notifyListeners();
  }

  Future<void> _saveBest(int value) {
    final target = store;
    if (target == null) return _pendingBestWrite;
    _pendingBestWrite = _pendingBestWrite.then((_) async {
      if (value != best) return;
      var failed = false;
      try {
        await target.save(value);
      } catch (_) {
        failed = true;
      }
      if (_disposed || best != value || bestSaveFailed == failed) return;
      bestSaveFailed = failed;
      notifyListeners();
    });
    return _pendingBestWrite;
  }

  // Serialize resets with writes so an old high score cannot reappear.
  Future<bool> resetBest() async {
    final previous = best;
    var cleared = false;
    _pendingBestWrite = _pendingBestWrite.then((_) async {
      try {
        await store?.clear();
      } catch (_) {
        return;
      }
      cleared = true;
      if (_disposed || best != previous) return;
      best = 0;
      _beatBest = false;
      bestSaveFailed = false;
      notifyListeners();
    });
    await _pendingBestWrite;
    return cleared;
  }

  double get occupancy => board.where((v) => v != -1).length / (_n * _n);

  bool canPlace(PieceDef def, int anchorRow, int anchorCol) {
    for (final (dr, dc) in def.cells) {
      final r = anchorRow + dr;
      final c = anchorCol + dc;
      if (r < 0 || r >= _n || c < 0 || c >= _n) return false;
      if (board[r * _n + c] != -1) return false;
    }
    return true;
  }

  bool isPlayable(PieceDef def) {
    final lastRow = _n - def.height;
    final lastCol = _n - def.width;
    for (var r = 0; r <= lastRow; r++) {
      for (var c = 0; c <= lastCol; c++) {
        if (canPlace(def, r, c)) return true;
      }
    }
    return false;
  }

  bool isTrayPlayable(int slot) {
    final piece = tray[slot];
    return piece != null && isPlayable(piece.def);
  }

  PlacementPreview previewAt(
    int slot,
    int anchorRow,
    int anchorCol, {
    bool includeLines = true,
  }) {
    final piece = tray[slot];
    if (piece == null) {
      return PlacementPreview(
        valid: false,
        anchorRow: anchorRow,
        anchorCol: anchorCol,
        cells: const {},
      );
    }
    final cells = piece.def.cells
        .map((cell) => (anchorRow + cell.$1, anchorCol + cell.$2))
        .toSet();
    final valid = canPlace(piece.def, anchorRow, anchorCol);
    if (!valid || !includeLines) {
      return PlacementPreview(
        valid: valid,
        anchorRow: anchorRow,
        anchorCol: anchorCol,
        cells: cells,
      );
    }
    final rows = <int>{};
    final cols = <int>{};
    // Stop at the first gap instead of allocating 16 lists on every drag step.
    bool fullLine(int row, int col, int dr, int dc) {
      for (var i = 0; i < _n; i++) {
        if (board[row * _n + col] == -1 && !cells.contains((row, col))) {
          return false;
        }
        row += dr;
        col += dc;
      }
      return true;
    }

    for (var i = 0; i < _n; i++) {
      if (fullLine(i, 0, 0, 1)) rows.add(i);
      if (fullLine(0, i, 1, 0)) cols.add(i);
    }
    return PlacementPreview(
      valid: true,
      anchorRow: anchorRow,
      anchorCol: anchorCol,
      cells: cells,
      rowsToClear: rows,
      colsToClear: cols,
    );
  }

  /// A preview has no side effects. Points still change only on placement.
  ScoreResult scoreFor(PlacementPreview preview) {
    assert(preview.valid);
    return Scoring.score(
      cells: preview.cells.length,
      lines: preview.linesToClear,
      streakBefore: streak,
    );
  }

  /// Places tray [slot] at the anchor. Returns false (no state change) if invalid.
  bool place(int slot, int anchorRow, int anchorCol) {
    if (gameOver) return false;
    final piece = tray[slot];
    if (piece == null) return false;
    final preview = previewAt(slot, anchorRow, anchorCol);
    if (!preview.valid) return false;

    for (final (r, c) in preview.cells) {
      board[r * _n + c] = piece.colorIndex;
    }
    tray[slot] = null;
    placementSeq++;
    lastPlacedCells = preview.cells;
    lastClearedRows = preview.rowsToClear;
    lastClearedCols = preview.colsToClear;

    final lines = preview.linesToClear;
    if (lines > 0) {
      for (var r = 0; r < _n; r++) {
        for (var c = 0; c < _n; c++) {
          if (preview.rowsToClear.contains(r) ||
              preview.colsToClear.contains(c)) {
            board[r * _n + c] = -1;
          }
        }
      }
    }

    final result = scoreFor(preview);
    streak = result.newStreak;
    lastGained = result.gained;
    lastMultiplier = result.multiplier;
    lastLines = lines;
    score += result.gained;
    piecesPlaced++;
    linesCleared += lines;
    if (result.multiplier > maxCombo) maxCombo = result.multiplier;
    if (score > best) {
      best = score;
      _beatBest = true;
      unawaited(_saveBest(best));
    }

    adjuster.recordPlacement(linesCleared: lines, occupancy: occupancy);

    if (tray.every((p) => p == null)) {
      _dealTray();
    }
    _checkGameOver();
    hasActiveRun = !gameOver;
    if (gameOver) {
      _runClock.stop();
      stats = stats.finish(
        elapsed: elapsedSeconds,
        cleared: linesCleared,
        peak: maxCombo,
      );
      unawaited(_saveStats());
    }
    unawaited(_writeSnapshot(gameOver ? null : _toSnapshot()));
    notifyListeners();
    return true;
  }

  Future<void> restart() {
    _beatBest = false;
    board = List.filled(_n * _n, -1);
    tray = [null, null, null];
    score = 0;
    streak = 0;
    dealtHandIndex = 0;
    elapsedSeconds = 0;
    linesCleared = 0;
    maxCombo = 0;
    piecesPlaced = 0;
    lastGained = 0;
    lastMultiplier = 0;
    lastLines = 0;
    lastPlacedCells = const {};
    lastClearedRows = const {};
    lastClearedCols = const {};
    gameOver = false;
    hasActiveRun = true;
    hasSavedGame = false;
    adjuster.reset();
    _dealTray();
    _checkGameOver();
    final write = _writeSnapshot(null);
    notifyListeners();
    return write;
  }

  void _dealTray() {
    final defs = _generator.dealTray(
      probs: adjuster.probabilitiesFor(score),
      dealtHandIndex: dealtHandIndex++,
    );
    tray = defs
        .map<TrayPiece?>((def) => TrayPiece(def, _rng.nextInt(_colorCount)))
        .toList();
    traySeq++;
  }

  /// Strict rule (spec §6): run ends iff no remaining piece fits anywhere.
  void _checkGameOver() {
    final anyPlayable = tray.whereType<TrayPiece>().any(
      (p) => isPlayable(p.def),
    );
    gameOver = !anyPlayable;
  }
}
