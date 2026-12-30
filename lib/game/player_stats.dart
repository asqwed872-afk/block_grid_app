import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_config.dart';

/// Totals for finished games only. A resumed run contributes once, at game over.
class PlayerStats {
  const PlayerStats({
    this.games = 0,
    this.seconds = 0,
    this.lines = 0,
    this.combo = 0,
  });

  final int games;
  final int seconds;
  final int lines;
  final int combo;

  PlayerStats finish({
    required int elapsed,
    required int cleared,
    required int peak,
  }) => PlayerStats(
    games: games + 1,
    seconds: seconds + elapsed,
    lines: lines + cleared,
    combo: max(combo, peak),
  );
}

class PlayerStatsStore {
  Future<PlayerStats> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.get(GameConfig.statsKey);
    if (raw is! String) return const PlayerStats();
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return const PlayerStats();
      int count(String key) {
        final value = data[key];
        return value is int && value >= 0 ? value : 0;
      }

      return PlayerStats(
        games: count('games'),
        seconds: count('seconds'),
        lines: count('lines'),
        combo: min(GameConfig.comboCap, count('combo')),
      );
    } on FormatException {
      return const PlayerStats();
    }
  }

  Future<void> save(PlayerStats stats) async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode({
      'games': stats.games,
      'seconds': stats.seconds,
      'lines': stats.lines,
      'combo': stats.combo,
    });
    if (!await prefs.setString(GameConfig.statsKey, json)) {
      throw StateError('Could not write player statistics');
    }
  }
}
