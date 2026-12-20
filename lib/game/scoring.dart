import 'dart:math';

import 'game_config.dart';

class ScoreResult {
  final int gained;
  final int multiplier;
  final int newStreak;
  const ScoreResult(this.gained, this.multiplier, this.newStreak);
}

class Scoring {
  static int lineBase(int lines) => 10 * lines + 10 * lines * (lines - 1) ~/ 2;

  static ScoreResult score({
    required int cells,
    required int lines,
    required int streakBefore,
  }) {
    final newStreak = lines > 0 ? streakBefore + 1 : 0;
    final multiplier = lines > 0 ? min(newStreak, GameConfig.comboCap) : 0;
    return ScoreResult(
      cells + lineBase(lines) * multiplier,
      multiplier,
      newStreak,
    );
  }
}
