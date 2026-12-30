/// External support page (Ko-fi).
const supportUrl = 'https://ko-fi.com/asqwed872_afk';

/// Keep in sync with the version in pubspec.yaml (checked by a test).
const appVersion = '0.2.0';

/// All tuning constants in one place (spec §13).
class GameConfig {
  static const boardSize = 8;

  // Base class probabilities (percent).
  static const easyPercent = 50.0;
  static const mediumPercent = 35.0;
  static const hardPercent = 15.0;

  static const scoreShiftDivisor = 250.0;
  static const scoreShiftCap = 10.0;

  static const formWindowSize = 12;
  static const hotMinLines = 4;
  static const struggleMaxLines = 0;
  static const struggleMinOccupancy = 0.65;

  static const minShift = -10.0;
  static const maxShift = 20.0;
  static const struggleShift = -10.0;
  static const adaptiveGainWeak = 0.5;
  static const adaptiveGainMedium = 1.0;
  static const adaptiveGainStrong = 1.5;

  static const openingNoHardTrays = 2;

  static const comboCap = 5;
  static const bestScoreKey = 'best_score_v1';
  static const statsKey = 'completed_runs_v1';
  static const savedGameKey = 'saved_game_v1';

  static const settingsHapticsKey = 'settings_haptics_enabled';
  static const settingsAnimationsKey = 'settings_animations_enabled';
  static const settingsPreviewLinesKey = 'settings_preview_lines_enabled';
  static const settingsLocaleKey = 'settings_locale_code';
  static const settingsAdaptiveDifficultyKey =
      'settings_adaptive_difficulty';
  static const settingsSfxEnabledKey = 'settings_sfx_enabled';
  static const settingsMusicEnabledKey = 'settings_music_enabled';
  static const settingsSfxVolumeKey = 'settings_sfx_volume';
  static const settingsMusicVolumeKey = 'settings_music_volume';
  static const settingsThemeKey = 'settings_theme';
  static const settingsCustomBackgroundKey = 'settings_custom_background_path';
  static const settingsCustomPlaceSoundKey = 'settings_custom_place_sound_path';
  static const settingsCustomClearSoundKey = 'settings_custom_clear_sound_path';
  static const settingsCustomLoseSoundKey = 'settings_custom_lose_sound_path';
}
