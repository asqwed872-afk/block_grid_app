import 'package:shared_preferences/shared_preferences.dart';

import 'game_config.dart';

abstract class BestScoreStore {
  Future<int> load();
  Future<void> save(int value);
  Future<void> clear();
}

class SharedPrefsBestScoreStore implements BestScoreStore {
  @override
  Future<int> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.get(GameConfig.bestScoreKey);
    return value is int && value >= 0 ? value : 0;
  }

  @override
  Future<void> save(int value) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setInt(GameConfig.bestScoreKey, value)) {
      throw StateError('Could not write best score');
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(GameConfig.bestScoreKey)) {
      throw StateError('Could not remove best score');
    }
  }
}
