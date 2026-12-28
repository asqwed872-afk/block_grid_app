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
    'pt',
    'pt_BR',
    'de',
    'fr',
  ];

  static const List<String> supportedThemeCodes = ['dark', 'light', 'gradient'];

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
      customBackgroundPath: customBackgroundPath ?? this.customBackgroundPath,
      customPlaceSoundPath: customPlaceSoundPath ?? this.customPlaceSoundPath,
      customClearSoundPath: customClearSoundPath ?? this.customClearSoundPath,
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
  bool _rewriteAll = false;
  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    T? read<T>(String key) {
      final value = prefs.get(key);
      return value is T ? value : null;
    }

    final rawLocale = read<String>(GameConfig.settingsLocaleKey) ?? 'system';
    final localeCode = AppSettings.supportedLocaleCodes.contains(rawLocale)
        ? rawLocale
        : 'system';
    final rawDifficulty =
        read<String>(GameConfig.settingsAdaptiveDifficultyKey) ?? 'off';
    final adaptiveDifficulty =
        AppSettings.supportedAdaptiveDifficulties.contains(rawDifficulty)
        ? rawDifficulty
        : 'off';
    final rawTheme = read<String>(GameConfig.settingsThemeKey) ?? 'dark';
    final themeCode = AppSettings.supportedThemeCodes.contains(rawTheme)
        ? rawTheme
        : 'dark';
    return AppSettings(
      hapticsEnabled: read<bool>(GameConfig.settingsHapticsKey) ?? true,
      animationsEnabled: read<bool>(GameConfig.settingsAnimationsKey) ?? true,
      previewLinesEnabled:
          read<bool>(GameConfig.settingsPreviewLinesKey) ?? true,
      localeCode: localeCode,
      sfxEnabled: read<bool>(GameConfig.settingsSfxEnabledKey) ?? true,
      musicEnabled: read<bool>(GameConfig.settingsMusicEnabledKey) ?? false,
      sfxVolume: _clampVolume(
        read<double>(GameConfig.settingsSfxVolumeKey) ??
            AppSettings.defaultSfxVolume,
        AppSettings.defaultSfxVolume,
      ),
      musicVolume: _clampVolume(
        read<double>(GameConfig.settingsMusicVolumeKey) ??
            AppSettings.defaultMusicVolume,
        AppSettings.defaultMusicVolume,
      ),
      adaptiveDifficulty: adaptiveDifficulty,
      themeCode: themeCode,
      customBackgroundPath:
          read<String>(GameConfig.settingsCustomBackgroundKey) ?? '',
      customPlaceSoundPath:
          read<String>(GameConfig.settingsCustomPlaceSoundKey) ?? '',
      customClearSoundPath:
          read<String>(GameConfig.settingsCustomClearSoundKey) ?? '',
      customLoseSoundPath:
          read<String>(GameConfig.settingsCustomLoseSoundKey) ?? '',
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    // A slider can emit many updates. Submit changed keys together so a
    // previous drag position cannot overwrite a newer value between awaits.
    final values = <String, Object>{
      GameConfig.settingsHapticsKey: settings.hapticsEnabled,
      GameConfig.settingsAnimationsKey: settings.animationsEnabled,
      GameConfig.settingsPreviewLinesKey: settings.previewLinesEnabled,
      GameConfig.settingsLocaleKey: settings.localeCode,
      GameConfig.settingsSfxEnabledKey: settings.sfxEnabled,
      GameConfig.settingsMusicEnabledKey: settings.musicEnabled,
      GameConfig.settingsSfxVolumeKey: settings.sfxVolume,
      GameConfig.settingsMusicVolumeKey: settings.musicVolume,
      GameConfig.settingsAdaptiveDifficultyKey: settings.adaptiveDifficulty,
      GameConfig.settingsThemeKey: settings.themeCode,
      GameConfig.settingsCustomBackgroundKey: settings.customBackgroundPath,
      GameConfig.settingsCustomPlaceSoundKey: settings.customPlaceSoundPath,
      GameConfig.settingsCustomClearSoundKey: settings.customClearSoundPath,
      GameConfig.settingsCustomLoseSoundKey: settings.customLoseSoundPath,
    };
    // SharedPreferences can update its memory cache before a disk write fails.
    // After any failure retry all keys, including ones that look unchanged.
    final rewriteAll = _rewriteAll;
    _rewriteAll = true;
    final results = await Future.wait([
      for (final entry in values.entries)
        if (rewriteAll || prefs.get(entry.key) != entry.value)
          switch (entry.value) {
            final bool value => prefs.setBool(entry.key, value),
            final double value => prefs.setDouble(entry.key, value),
            final String value => prefs.setString(entry.key, value),
            _ => throw StateError('Unsupported preference type'),
          },
    ]);
    if (results.contains(false)) {
      throw StateError('Could not write settings');
    }
    _rewriteAll = false;
  }
}
