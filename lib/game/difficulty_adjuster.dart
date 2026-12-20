import 'dart:math';

import 'game_config.dart';
import 'models.dart';

enum AdaptiveDifficulty { off, weak, medium, strong }

/// Computes class probabilities from run statistics only (spec §5).
/// Never sees the board layout beyond occupancy at window evaluation,
/// and never chooses pieces — [PieceGenerator] draws with these probs.
class DifficultyAdjuster {
  AdaptiveDifficulty level;

  int formShift = 0;
  bool struggle = false;

  int _windowPlacements = 0;
  int _windowLines = 0;

  int get windowPlacements => _windowPlacements;
  int get windowLines => _windowLines;

  DifficultyAdjuster({this.level = AdaptiveDifficulty.medium});

  void setLevel(AdaptiveDifficulty value) {
    level = value;
  }

  void restore({
    required int formShift,
    required bool struggle,
    required int windowPlacements,
    required int windowLines,
  }) {
    this.formShift = formShift;
    this.struggle = struggle;
    _windowPlacements = windowPlacements < 0 ? 0 : windowPlacements;
    _windowLines = windowLines < 0 ? 0 : windowLines;
  }

  void reset() {
    formShift = 0;
    struggle = false;
    _windowPlacements = 0;
    _windowLines = 0;
  }

  double scoreShiftFor(int score) =>
      min(GameConfig.scoreShiftCap, score / GameConfig.scoreShiftDivisor);

  double get _gain => switch (level) {
    AdaptiveDifficulty.off => 0,
    AdaptiveDifficulty.weak => GameConfig.adaptiveGainWeak,
    AdaptiveDifficulty.medium => GameConfig.adaptiveGainMedium,
    AdaptiveDifficulty.strong => GameConfig.adaptiveGainStrong,
  };

  ClassProbabilities probabilitiesFor(int score) {
    if (level == AdaptiveDifficulty.off) {
      return ClassProbabilities.neutral;
    }
    final gain = _gain;
    final double totalShift;
    if (struggle) {
      totalShift = (GameConfig.struggleShift * gain)
          .clamp(GameConfig.minShift, GameConfig.maxShift)
          .toDouble();
    } else {
      totalShift = ((scoreShiftFor(score) + formShift) * gain)
          .clamp(GameConfig.minShift, GameConfig.maxShift)
          .toDouble();
    }
    return ClassProbabilities(
      easy: (GameConfig.easyPercent - totalShift) / 100,
      medium: GameConfig.mediumPercent / 100,
      hard: (GameConfig.hardPercent + totalShift) / 100,
    );
  }

  /// Call after line clearing for every successful placement.
  void recordPlacement({required int linesCleared, required double occupancy}) {
    _windowPlacements++;
    _windowLines += linesCleared;
    if (_windowPlacements < GameConfig.formWindowSize) return;

    struggle =
        _windowLines <= GameConfig.struggleMaxLines &&
        occupancy >= GameConfig.struggleMinOccupancy;
    if (struggle) {
      formShift = -10;
    } else if (_windowLines >= GameConfig.hotMinLines) {
      formShift = 10;
    } else {
      formShift = 0;
    }
    _windowPlacements = 0;
    _windowLines = 0;
  }
}
