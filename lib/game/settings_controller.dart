import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import 'settings_store.dart';

class AppSettingsController extends ChangeNotifier {
  final SettingsStore? store;
  final Future<void> Function(String)? deleteUnusedCopy;
  final _pendingCleanup = <String>{};
  AppSettings _settings;
  Future<void> _pendingSave = Future<void>.value();
  int _revision = 0;
  bool _saveFailed = false;
  bool _disposed = false;
  bool get saveFailed => _saveFailed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  AppSettingsController({
    this.store,
    this.deleteUnusedCopy,
    AppSettings initial = const AppSettings(),
  }) : _settings = initial;

  AppSettings get settings => _settings;
  bool get hapticsEnabled => _settings.hapticsEnabled;
  bool get animationsEnabled => _settings.animationsEnabled;
  bool get previewLinesEnabled => _settings.previewLinesEnabled;
  String get localeCode => _settings.localeCode;
  bool get sfxEnabled => _settings.sfxEnabled;
  bool get sfxAudible => sfxEnabled && sfxVolume > 0;
  bool get musicEnabled => _settings.musicEnabled;
  double get sfxVolume => _settings.sfxVolume;
  double get musicVolume => _settings.musicVolume;
  String get adaptiveDifficulty => _settings.adaptiveDifficulty;
  String get themeCode => _settings.themeCode;
  String get customBackgroundPath => _settings.customBackgroundPath;
  String get customPlaceSoundPath => _settings.customPlaceSoundPath;
  String get customClearSoundPath => _settings.customClearSoundPath;
  String get customLoseSoundPath => _settings.customLoseSoundPath;

  Locale? get locale {
    switch (_settings.localeCode) {
      case 'system':
        return null;
      case 'pt_BR':
        return const Locale('pt', 'BR');
      case 'ru':
      case 'en':
      case 'es':
      case 'pt':
      case 'de':
      case 'fr':
        return Locale(_settings.localeCode);
      default:
        return null;
    }
  }

  Future<void> load() async {
    final store = this.store;
    if (store == null) return;
    final revision = _revision;
    await _pendingSave;
    if (_disposed || revision != _revision) return;
    final loaded = await store.load();
    final sanitized = await _withoutMissingFiles(loaded);
    if (_disposed || revision != _revision) return;
    _settings = sanitized;
    if (sanitized != loaded) {
      await persist();
    }
    if (!_disposed) notifyListeners();
  }

  Future<String> _existingPath(String path) async {
    if (path.isEmpty) return '';
    try {
      return await File(path).exists() ? path : '';
    } catch (_) {
      return '';
    }
  }

  Future<AppSettings> _withoutMissingFiles(AppSettings s) async {
    final bg = await _existingPath(s.customBackgroundPath);
    final place = await _existingPath(s.customPlaceSoundPath);
    final clear = await _existingPath(s.customClearSoundPath);
    final lose = await _existingPath(s.customLoseSoundPath);
    if (bg == s.customBackgroundPath &&
        place == s.customPlaceSoundPath &&
        clear == s.customClearSoundPath &&
        lose == s.customLoseSoundPath) {
      return s;
    }
    return s.copyWith(
      customBackgroundPath: bg,
      customPlaceSoundPath: place,
      customClearSoundPath: clear,
      customLoseSoundPath: lose,
    );
  }

  Future<void> setHapticsEnabled(bool value) =>
      _apply(_settings.copyWith(hapticsEnabled: value));

  Future<void> setAnimationsEnabled(bool value) =>
      _apply(_settings.copyWith(animationsEnabled: value));

  Future<void> setPreviewLinesEnabled(bool value) =>
      _apply(_settings.copyWith(previewLinesEnabled: value));

  Future<void> setLocaleCode(String value) => _apply(
    _settings.copyWith(
      localeCode: AppSettings.supportedLocaleCodes.contains(value)
          ? value
          : 'system',
    ),
  );

  Future<void> setSfxEnabled(bool value) =>
      _apply(_settings.copyWith(sfxEnabled: value));

  Future<void> setMusicEnabled(bool value) =>
      _apply(_settings.copyWith(musicEnabled: value));

  Future<void> toggleMusic() {
    final enable = !musicEnabled || musicVolume == 0;
    return _apply(
      _settings.copyWith(
        musicEnabled: enable,
        musicVolume: enable && musicVolume == 0
            ? AppSettings.defaultMusicVolume
            : musicVolume,
      ),
    );
  }

  Future<void> setSfxVolume(double value) =>
      _apply(_settings.copyWith(sfxVolume: value.clamp(0.0, 1.0).toDouble()));

  Future<void> setMusicVolume(double value) =>
      _apply(_settings.copyWith(musicVolume: value.clamp(0.0, 1.0).toDouble()));

  Future<void> setAdaptiveDifficulty(String value) => _apply(
    _settings.copyWith(
      adaptiveDifficulty:
          AppSettings.supportedAdaptiveDifficulties.contains(value)
          ? value
          : 'off',
    ),
  );

  Future<void> persist() {
    final target = store;
    if (target == null) return _pendingSave;
    final revision = ++_revision;
    final current = _settings;
    // Skip intermediate slider positions queued behind a slow save.
    _pendingSave = _pendingSave.then((_) async {
      if (revision != _revision) return;
      var failed = false;
      try {
        await target.save(current);
      } catch (_) {
        failed = true;
      }
      if (!failed && revision == _revision && _pendingCleanup.isNotEmpty) {
        await _cleanUnusedCopies();
      }
      if (_disposed || revision != _revision || _saveFailed == failed) return;
      _saveFailed = failed;
      notifyListeners();
    });
    return _pendingSave;
  }

  Future<void> selectTheme(String value) {
    if (!AppSettings.supportedThemeCodes.contains(value)) {
      return Future.value();
    }
    return _apply(
      _settings.copyWith(themeCode: value, customBackgroundPath: ''),
    );
  }

  Future<void> setCustomBackgroundPath(String path) =>
      _apply(_settings.copyWith(customBackgroundPath: path));

  Future<void> clearCustomBackground() => setCustomBackgroundPath('');

  Future<void> setCustomPlaceSoundPath(String path) =>
      _apply(_settings.copyWith(customPlaceSoundPath: path));

  Future<void> clearCustomPlaceSoundPath() => setCustomPlaceSoundPath('');

  Future<void> setCustomClearSoundPath(String path) =>
      _apply(_settings.copyWith(customClearSoundPath: path));

  Future<void> clearCustomClearSoundPath() => setCustomClearSoundPath('');

  Future<void> setCustomLoseSoundPath(String path) =>
      _apply(_settings.copyWith(customLoseSoundPath: path));

  Future<void> clearCustomLoseSoundPath() => setCustomLoseSoundPath('');

  Set<String> _mediaPaths(AppSettings settings) => {
    settings.customBackgroundPath,
    settings.customPlaceSoundPath,
    settings.customClearSoundPath,
    settings.customLoseSoundPath,
  }..remove('');

  // Old preferences may still point to these files until the write succeeds.
  Future<void> _cleanUnusedCopies() async {
    for (final path in _pendingCleanup.toList()) {
      if (_mediaPaths(_settings).contains(path)) continue;
      try {
        await deleteUnusedCopy!(path);
        _pendingCleanup.remove(path);
      } catch (_) {
        // A cleanup error must not turn a successful settings write into a failure.
      }
    }
  }

  Future<void> _apply(AppSettings next) async {
    if (next == _settings) {
      return _saveFailed ? persist() : _pendingSave;
    }
    if (deleteUnusedCopy != null &&
        (next.customBackgroundPath != customBackgroundPath ||
            next.customPlaceSoundPath != customPlaceSoundPath ||
            next.customClearSoundPath != customClearSoundPath ||
            next.customLoseSoundPath != customLoseSoundPath)) {
      _pendingCleanup.addAll(_mediaPaths(_settings));
      _pendingCleanup.removeAll(_mediaPaths(next));
    }
    _settings = next;
    notifyListeners();
    await persist();
  }
}
