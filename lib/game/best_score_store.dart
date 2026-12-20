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
    return prefs.getInt(GameConfig.bestScoreKey) ?? 0;
  }

  @override
  Future<void> save(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(GameConfig.bestScoreKey, value);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(GameConfig.bestScoreKey);
  }
}
