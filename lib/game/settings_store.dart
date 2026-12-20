import 'package:shared_preferences/shared_preferences.dart';

import 'game_config.dart';

class AppSettings {
  final bool hapticsEnabled;
  final bool animationsEnabled;
  final bool previewLinesEnabled;
  final String localeCode;
  final bool sfxEnabled;
  final bool musicEnabled;
  final double sfxVolume;
  final double musicVolume;
  final String adaptiveDifficulty;
  final String themeCode;
  final String customBackgroundPath;
  final String customPlaceSoundPath;
  final String customClearSoundPath;
  final String customLoseSoundPath;

  const AppSettings({
    this.hapticsEnabled = true,
    this.animationsEnabled = true,
    this.previewLinesEnabled = true,
    this.localeCode = 'system',
    this.sfxEnabled = true,
    this.musicEnabled = false,
    this.sfxVolume = defaultSfxVolume,
    this.musicVolume = defaultMusicVolume,
    this.adaptiveDifficulty = 'off',
    this.themeCode = 'dark',
    this.customBackgroundPath = '',
    this.customPlaceSoundPath = '',
    this.customClearSoundPath = '',
    this.customLoseSoundPath = '',
  });

  static const double defaultSfxVolume = 0.8;
  static const double defaultMusicVolume = 0.3;

  static const List<String> supportedLocaleCodes = [
    'system',
    'ru',
    'en',
    'es',
    'pt_BR',
    'de',
    'fr',
  ];

  static const List<String> supportedThemeCodes = [
    'dark',
    'light',
    'gradient',
  ];

  static const List<String> supportedAdaptiveDifficulties = [
    'off',
    'weak',
    'medium',
    'strong',
  ];

  AppSettings copyWith({
    bool? hapticsEnabled,
    bool? animationsEnabled,
    bool? previewLinesEnabled,
    String? localeCode,
    bool? sfxEnabled,
    bool? musicEnabled,
    double? sfxVolume,
    double? musicVolume,
    String? adaptiveDifficulty,
    String? themeCode,
    String? customBackgroundPath,
    String? customPlaceSoundPath,
    String? customClearSoundPath,
    String? customLoseSoundPath,
  }) {
    return AppSettings(
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      previewLinesEnabled: previewLinesEnabled ?? this.previewLinesEnabled,
      localeCode: localeCode ?? this.localeCode,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      musicEnabled: musicEnabled ?? this.musicEnabled,
      sfxVolume: sfxVolume ?? this.sfxVolume,
      musicVolume: musicVolume ?? this.musicVolume,
      adaptiveDifficulty: adaptiveDifficulty ?? this.adaptiveDifficulty,
      themeCode: themeCode ?? this.themeCode,
      customBackgroundPath:
          customBackgroundPath ?? this.customBackgroundPath,
      customPlaceSoundPath:
          customPlaceSoundPath ?? this.customPlaceSoundPath,
      customClearSoundPath:
          customClearSoundPath ?? this.customClearSoundPath,
      customLoseSoundPath: customLoseSoundPath ?? this.customLoseSoundPath,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.hapticsEnabled == hapticsEnabled &&
        other.animationsEnabled == animationsEnabled &&
        other.previewLinesEnabled == previewLinesEnabled &&
        other.localeCode == localeCode &&
        other.sfxEnabled == sfxEnabled &&
        other.musicEnabled == musicEnabled &&
        other.sfxVolume == sfxVolume &&
        other.musicVolume == musicVolume &&
        other.adaptiveDifficulty == adaptiveDifficulty &&
        other.themeCode == themeCode &&
        other.customBackgroundPath == customBackgroundPath &&
        other.customPlaceSoundPath == customPlaceSoundPath &&
        other.customClearSoundPath == customClearSoundPath &&
        other.customLoseSoundPath == customLoseSoundPath;
  }

  @override
  int get hashCode => Object.hash(
    hapticsEnabled,
    animationsEnabled,
    previewLinesEnabled,
    localeCode,
    sfxEnabled,
    musicEnabled,
    sfxVolume,
    musicVolume,
    adaptiveDifficulty,
    themeCode,
    customBackgroundPath,
    customPlaceSoundPath,
    customClearSoundPath,
    customLoseSoundPath,
  );
}

abstract class SettingsStore {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

double _clampVolume(double value, double fallback) {
  if (value.isNaN) return fallback;
  return value.clamp(0.0, 1.0).toDouble();
}

class SharedPrefsSettingsStore implements SettingsStore {
  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawLocale = prefs.getString(GameConfig.settingsLocaleKey) ?? 'system';
    final localeCode = AppSettings.supportedLocaleCodes.contains(rawLocale)
        ? rawLocale
        : 'system';
    final rawDifficulty =
        prefs.getString(GameConfig.settingsAdaptiveDifficultyKey) ?? 'off';
    final adaptiveDifficulty =
        AppSettings.supportedAdaptiveDifficulties.contains(rawDifficulty)
        ? rawDifficulty
        : 'off';
    final rawTheme = prefs.getString(GameConfig.settingsThemeKey) ?? 'dark';
    final themeCode = AppSettings.supportedThemeCodes.contains(rawTheme)
        ? rawTheme
        : 'dark';
    return AppSettings(
      hapticsEnabled: prefs.getBool(GameConfig.settingsHapticsKey) ?? true,
      animationsEnabled:
          prefs.getBool(GameConfig.settingsAnimationsKey) ?? true,
      previewLinesEnabled:
          prefs.getBool(GameConfig.settingsPreviewLinesKey) ?? true,
      localeCode: localeCode,
      sfxEnabled: prefs.getBool(GameConfig.settingsSfxEnabledKey) ?? true,
      musicEnabled: prefs.getBool(GameConfig.settingsMusicEnabledKey) ?? false,
      sfxVolume: _clampVolume(
        prefs.getDouble(GameConfig.settingsSfxVolumeKey) ??
            AppSettings.defaultSfxVolume,
        AppSettings.defaultSfxVolume,
      ),
      musicVolume: _clampVolume(
        prefs.getDouble(GameConfig.settingsMusicVolumeKey) ??
            AppSettings.defaultMusicVolume,
        AppSettings.defaultMusicVolume,
      ),
      adaptiveDifficulty: adaptiveDifficulty,
      themeCode: themeCode,
      customBackgroundPath:
          prefs.getString(GameConfig.settingsCustomBackgroundKey) ?? '',
      customPlaceSoundPath:
          prefs.getString(GameConfig.settingsCustomPlaceSoundKey) ?? '',
      customClearSoundPath:
          prefs.getString(GameConfig.settingsCustomClearSoundKey) ?? '',
      customLoseSoundPath:
          prefs.getString(GameConfig.settingsCustomLoseSoundKey) ?? '',
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      GameConfig.settingsHapticsKey,
      settings.hapticsEnabled,
    );
    await prefs.setBool(
      GameConfig.settingsAnimationsKey,
      settings.animationsEnabled,
    );
    await prefs.setBool(
      GameConfig.settingsPreviewLinesKey,
      settings.previewLinesEnabled,
    );
    await prefs.setString(
      GameConfig.settingsLocaleKey,
      settings.localeCode,
    );
    await prefs.setBool(GameConfig.settingsSfxEnabledKey, settings.sfxEnabled);
    await prefs.setBool(
      GameConfig.settingsMusicEnabledKey,
      settings.musicEnabled,
    );
    await prefs.setDouble(
      GameConfig.settingsSfxVolumeKey,
      settings.sfxVolume,
    );
    await prefs.setDouble(
      GameConfig.settingsMusicVolumeKey,
      settings.musicVolume,
    );
    await prefs.setString(
      GameConfig.settingsAdaptiveDifficultyKey,
      settings.adaptiveDifficulty,
    );
    await prefs.setString(GameConfig.settingsThemeKey, settings.themeCode);
    await prefs.setString(
      GameConfig.settingsCustomBackgroundKey,
      settings.customBackgroundPath,
    );
    await prefs.setString(
      GameConfig.settingsCustomPlaceSoundKey,
      settings.customPlaceSoundPath,
    );
    await prefs.setString(
      GameConfig.settingsCustomClearSoundKey,
      settings.customClearSoundPath,
    );
    await prefs.setString(
      GameConfig.settingsCustomLoseSoundKey,
      settings.customLoseSoundPath,
    );
  }
}
