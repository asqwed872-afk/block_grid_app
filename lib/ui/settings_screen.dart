import 'dart:async';

import 'package:flutter/material.dart';

import '../audio/game_audio.dart';
import '../game/game_config.dart';
import '../game/game_controller.dart';
import '../game/models.dart';
import '../game/piece_catalog.dart';
import '../game/settings_controller.dart';
import '../game/settings_store.dart';
import '../l10n/app_localizations.dart';
import '../services/media_import_service.dart';
import 'app_background.dart';
import 'board_view.dart';
import 'save_warning.dart';

class SettingsScreen extends StatefulWidget {
  final GameController game;
  final AppSettingsController settings;
  final GameAudio audio;
  final MediaImportService media;

  const SettingsScreen({
    super.key,
    required this.game,
    required this.settings,
    this.audio = const NoopGameAudio(),
    this.media = const MediaImportService(),
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  GameController get game => widget.game;
  AppSettingsController get settings => widget.settings;
  GameAudio get audio => widget.audio;
  String? _pendingImport;
  bool _validatingSound = false;
  bool _resettingBest = false;
  int _previewRevision = 0;

  void _stopPreview() {
    _previewRevision++;
    unawaited(audio.stopPreview());
  }

  @override
  void dispose() {
    _stopPreview();
    super.dispose();
  }

  Widget _importIcon(String key, IconData icon) => _pendingImport == key
      ? const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(icon, size: 18);

  void _click() {
    if (settings.sfxAudible) {
      audio.playClick();
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showStats(BuildContext context) async {
    _click();
    final l10n = AppLocalizations.of(context);
    final totals = game.stats;
    String two(int value) => value.toString().padLeft(2, '0');
    final time =
        '${totals.seconds ~/ 3600}:${two(totals.seconds ~/ 60 % 60)}:${two(totals.seconds % 60)}';
    await showDialog<void>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        Widget stat(IconData icon, String name, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Icon(icon, size: 22, color: scheme.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.bodyMedium),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.statistics),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              stat(
                Icons.sports_esports_outlined,
                l10n.finishedGames,
                '${totals.games}',
              ),
              stat(Icons.timer_outlined, l10n.playTime, time),
              stat(
                Icons.view_headline_rounded,
                l10n.totalLines,
                '${totals.lines}',
              ),
              stat(
                Icons.bolt_rounded,
                l10n.bestCombo,
                totals.combo >= 2 ? '×${totals.combo}' : '—',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    if (_resettingBest || game.best == 0) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _resettingBest = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(l10n.resetBestTitle),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.bestValue(game.best),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(l10n.resetBestBody),
            ],
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.reset),
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        final cleared = await game.resetBest();
        if (!cleared && context.mounted) {
          _showMessage(context, l10n.bestResetFailed);
        }
      }
    } finally {
      if (mounted) setState(() => _resettingBest = false);
    }
  }

  Widget _choiceTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String current,
    required List<String> options,
    required String Function(String) label,
    required Future<void> Function(String) onChanged,
    String? hint,
  }) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(label(current)),
    trailing: const Icon(Icons.chevron_right),
    onTap: () async {
      _click();
      final selected = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(title),
          children: [
            for (final code in options)
              ListTile(
                selected: code == current,
                leading: Icon(
                  code == current
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(label(code)),
                onTap: () => Navigator.pop(dialogContext, code),
              ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
                child: Text(
                  hint,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
          ],
        ),
      );
      if (selected == null || !context.mounted || selected == current) {
        return;
      }
      await onChanged(selected);
    },
  );

  String _languageName(AppLocalizations l10n, String code) {
    switch (code) {
      case 'ru':
        return l10n.languageRussian;
      case 'en':
        return l10n.languageEnglish;
      case 'es':
        return l10n.languageSpanish;
      case 'pt':
        return l10n.languagePortuguese;
      case 'pt_BR':
        return l10n.languagePortugueseBr;
      case 'de':
        return l10n.languageGerman;
      case 'fr':
        return l10n.languageFrench;
      default:
        return l10n.languageSystem;
    }
  }

  String _difficultyName(AppLocalizations l10n, String code) {
    switch (code) {
      case 'weak':
        return l10n.difficultyWeak;
      case 'medium':
        return l10n.difficultyMedium;
      case 'strong':
        return l10n.difficultyStrong;
      default:
        return l10n.difficultyOff;
    }
  }

  String _themeName(AppLocalizations l10n, String code) {
    switch (code) {
      case 'light':
        return l10n.themeLight;
      case 'gradient':
        return l10n.themeGradient;
      default:
        return l10n.themeDark;
    }
  }

  String _soundTitle(AppLocalizations l10n, GameSoundAction action) {
    switch (action) {
      case GameSoundAction.place:
        return l10n.soundPlace;
      case GameSoundAction.clear:
        return l10n.soundClear;
      case GameSoundAction.lose:
        return l10n.soundLose;
    }
  }

  IconData _soundIcon(GameSoundAction action) {
    switch (action) {
      case GameSoundAction.place:
        return Icons.touch_app_outlined;
      case GameSoundAction.clear:
        return Icons.auto_awesome_outlined;
      case GameSoundAction.lose:
        return Icons.sentiment_dissatisfied_outlined;
    }
  }

  String _soundActionKey(GameSoundAction action) {
    switch (action) {
      case GameSoundAction.place:
        return 'place';
      case GameSoundAction.clear:
        return 'clear';
      case GameSoundAction.lose:
        return 'lose';
    }
  }

  String _customSoundPath(GameSoundAction action) {
    switch (action) {
      case GameSoundAction.place:
        return settings.customPlaceSoundPath;
      case GameSoundAction.clear:
        return settings.customClearSoundPath;
      case GameSoundAction.lose:
        return settings.customLoseSoundPath;
    }
  }

  Future<void> _setCustomSoundPath(GameSoundAction action, String path) async {
    switch (action) {
      case GameSoundAction.place:
        await settings.setCustomPlaceSoundPath(path);
      case GameSoundAction.clear:
        await settings.setCustomClearSoundPath(path);
      case GameSoundAction.lose:
        await settings.setCustomLoseSoundPath(path);
    }
  }

  Future<void> _clearCustomSoundPath(GameSoundAction action) async {
    switch (action) {
      case GameSoundAction.place:
        await settings.clearCustomPlaceSoundPath();
      case GameSoundAction.clear:
        await settings.clearCustomClearSoundPath();
      case GameSoundAction.lose:
        await settings.clearCustomLoseSoundPath();
    }
  }

  Future<void> _previewAction(
    BuildContext context,
    GameSoundAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final customPath = _customSoundPath(action);
    final revision = ++_previewRevision;
    final ok = await audio.previewAction(action);
    if (!context.mounted ||
        revision != _previewRevision ||
        ok ||
        !settings.sfxAudible) {
      return;
    }
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    if (_customSoundPath(action) != customPath) return;
    // Audio output can fail temporarily. Only an explicit reset removes a sound.
    _showMessage(context, l10n.customSoundError);
  }

  Future<void> _importMedia(
    BuildContext context, {
    GameSoundAction? sound,
  }) async {
    if (_pendingImport != null) return;
    _stopPreview();
    final revision = _previewRevision;
    final l10n = AppLocalizations.of(context);
    final service = widget.media;
    final route = ModalRoute.of(context);
    final key = sound == null ? 'background' : _soundActionKey(sound);
    setState(() => _pendingImport = key);
    String? unused;
    try {
      final path = sound == null
          ? await service.pickAndImportBackground()
          : await service.pickAndImportSound(key);
      unused = path;
      if (path == null || !context.mounted || route?.isActive == false) return;
      if (sound != null) {
        final audible =
            settings.sfxAudible &&
            revision == _previewRevision &&
            route?.isCurrent != false;
        _validatingSound = true;
        final ok = await audio.previewFile(path, volume: audible ? null : 0);
        _validatingSound = false;
        if (!context.mounted || route?.isActive == false) return;
        if (audible &&
            (revision != _previewRevision || route?.isCurrent == false)) {
          _stopPreview();
        }
        if (!ok) {
          _showMessage(context, l10n.customSoundError);
          return;
        }
      }
      // The settings controller now owns the file, including write retries.
      unused = null;
      if (sound == null) {
        await settings.setCustomBackgroundPath(path);
      } else {
        await _setCustomSoundPath(sound, path);
      }
    } on MediaImportException catch (e) {
      if (!context.mounted || route?.isActive == false) return;
      if (e.error == MediaImportError.writeFailed) {
        _showMessage(context, l10n.mediaWriteFailed);
        return;
      }
      final tooLarge = e.error == MediaImportError.tooLarge;
      _showMessage(
        context,
        sound == null
            ? (tooLarge
                  ? l10n.backgroundTooLargeError
                  : l10n.backgroundInvalidError)
            : (tooLarge ? l10n.audioTooLargeError : l10n.audioUnsupportedError),
      );
    } catch (_) {
      if (!context.mounted || route?.isActive == false) return;
      _showMessage(
        context,
        sound == null ? l10n.backgroundInvalidError : l10n.customSoundError,
      );
    } finally {
      _validatingSound = false;
      if (mounted) setState(() => _pendingImport = null);
      if (unused != null) await service.deleteOwnedCopy(unused);
    }
  }

  Future<void> _resetSound(BuildContext context, GameSoundAction action) async {
    _stopPreview();
    _click();
    await _clearCustomSoundPath(action);
  }

  Future<void> _selectTheme(BuildContext context, String code) async {
    _click();
    await settings.selectTheme(code);
  }

  Future<void> _removeBackground(BuildContext context) async {
    _click();
    await settings.clearCustomBackground();
  }

  Widget _sectionTitle(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );

  Widget _volumeSlider(
    BuildContext context, {
    required String title,
    required double value,
    required ValueChanged<double> onChanged,
    required String valueLabel,
  }) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                Expanded(child: Text(title)),
                const SizedBox(width: 8),
                Text(valueLabel),
              ],
            ),
          ),
          MergeSemantics(
            child: Semantics(
              label: title,
              child: Slider(
                value: value,
                divisions: 10,
                label: valueLabel,
                semanticFormatterCallback: (v) =>
                    l10n.volumePercent((v * 100).round()),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _customSoundTile(
    BuildContext context,
    AppLocalizations l10n,
    GameSoundAction action,
  ) {
    final path = _customSoundPath(action);
    final title = _soundTitle(l10n, action);
    Widget actionLabel(String label) =>
        Text(label, semanticsLabel: '$title, $label');
    final fileName = path.isEmpty
        ? l10n.soundStandard
        : path.split(RegExp(r'[/\\]')).last;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_soundIcon(action), color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title),
                    Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: settings.sfxAudible && _pendingImport == null
                    ? () => _previewAction(context, action)
                    : null,
                icon: const Icon(Icons.play_arrow, size: 18),
                label: actionLabel(l10n.previewSound),
              ),
              TextButton.icon(
                onPressed: _pendingImport == null
                    ? () => _importMedia(context, sound: action)
                    : null,
                icon: _importIcon(_soundActionKey(action), Icons.folder_open),
                label: actionLabel(l10n.chooseSound),
              ),
              if (path.isNotEmpty)
                TextButton.icon(
                  onPressed: _pendingImport == _soundActionKey(action)
                      ? null
                      : () => _resetSound(context, action),
                  icon: const Icon(Icons.restore, size: 18),
                  label: actionLabel(l10n.resetSound),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _themeSwatch(BuildContext context, String code) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.outline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: DecoratedBox(decoration: AppVisuals.baseDecoration(code)),
      ),
    );
  }

  Widget _previewPosition() {
    // Keep an active run untouched. Without a save, show a fixed example
    // with all six colors so switching themes is easy to compare.
    final board = game.canContinue
        ? game.board
        : (List<int>.filled(64, -1)
            ..fillRange(9, 12, 4)
            ..[18] = 4
            ..fillRange(20, 23, 3)
            ..[30] = 3
            ..fillRange(41, 43, 5)
            ..fillRange(49, 51, 5));
    final pieces = game.canContinue
        ? game.tray.nonNulls
        : [
            TrayPiece(PieceCatalog.byId('E07'), 0),
            TrayPiece(PieceCatalog.byId('M05'), 1),
            TrayPiece(PieceCatalog.byId('E05'), 2),
          ];
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoardView(
              board: board,
              size: 80,
              preview: null,
              animationsEnabled: false,
            ),
            const SizedBox(width: 16),
            for (final piece in pieces)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: PieceCells(
                  def: piece.def,
                  cellSize: 14,
                  colorIndex: piece.colorIndex,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _backgroundPreview(
    BuildContext context,
    AppLocalizations l10n,
    AppSettings current,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.backgroundPreview,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: SizedBox(
              height: 96,
              width: double.infinity,
              child: AppBackground(
                settings: current,
                child: _previewPosition(),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (current.customBackgroundPath.isNotEmpty)
            Semantics(
              selected: true,
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.backgroundCustom,
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              l10n.backgroundStandard,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([settings, game]),
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final current = settings.settings;
        final activeTheme = current.customBackgroundPath.isEmpty
            ? current.themeCode
            : null;
        final scheme = Theme.of(context).colorScheme;
        final canReset = game.best > 0 && !_resettingBest;
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: scheme.onSurface,
            systemOverlayStyle: AppVisuals.systemUiOverlayStyle(current),
            title: Text(l10n.settings),
          ),
          bottomNavigationBar: settings.saveFailed
              ? SaveWarning(
                  message: l10n.settingsSaveFailed,
                  onRetry: settings.persist,
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
            children: [
              _choiceTile(
                context,
                icon: Icons.language,
                title: l10n.sectionLanguage,
                current: current.localeCode,
                options: AppSettings.supportedLocaleCodes,
                label: (code) => _languageName(l10n, code),
                onChanged: settings.setLocaleCode,
              ),
              _choiceTile(
                context,
                icon: Icons.tune_rounded,
                title: l10n.sectionDifficulty,
                current: current.adaptiveDifficulty,
                options: AppSettings.supportedAdaptiveDifficulties,
                label: (code) => _difficultyName(l10n, code),
                onChanged: settings.setAdaptiveDifficulty,
                hint: l10n.difficultyHint,
              ),
              _sectionTitle(context, l10n.sectionGameFeel),
              SwitchListTile(
                secondary: Icon(
                  Icons.vibration,
                  color: scheme.onSurfaceVariant,
                ),
                title: Text(l10n.settingsHaptics),
                value: current.hapticsEnabled,
                onChanged: (value) {
                  _click();
                  settings.setHapticsEnabled(value);
                },
              ),
              SwitchListTile(
                secondary: Icon(
                  Icons.animation,
                  color: scheme.onSurfaceVariant,
                ),
                title: Text(l10n.settingsAnimations),
                value: current.animationsEnabled,
                onChanged: (value) {
                  _click();
                  settings.setAnimationsEnabled(value);
                },
              ),
              SwitchListTile(
                secondary: Icon(
                  Icons.highlight_alt,
                  color: scheme.onSurfaceVariant,
                ),
                title: Text(l10n.settingsPreviewLines),
                value: current.previewLinesEnabled,
                onChanged: (value) {
                  _click();
                  settings.setPreviewLinesEnabled(value);
                },
              ),
              _sectionTitle(context, l10n.sectionSound),
              SwitchListTile(
                secondary: Icon(
                  Icons.volume_up_outlined,
                  color: scheme.onSurfaceVariant,
                ),
                title: Text(l10n.settingsSfx),
                value: current.sfxEnabled,
                onChanged: (value) {
                  settings.setSfxEnabled(value);
                  if (value) _click();
                },
              ),
              _volumeSlider(
                context,
                title: l10n.settingsSfxVolume,
                value: current.sfxVolume,
                valueLabel: l10n.volumePercent(
                  (current.sfxVolume * 100).round(),
                ),
                onChanged: (value) => settings.setSfxVolume(value),
              ),
              SwitchListTile(
                secondary: Icon(
                  Icons.music_note_outlined,
                  color: scheme.onSurfaceVariant,
                ),
                title: Text(l10n.settingsMusic),
                value: current.musicEnabled,
                onChanged: (value) {
                  _click();
                  settings.setMusicEnabled(value);
                },
              ),
              _volumeSlider(
                context,
                title: l10n.settingsMusicVolume,
                value: current.musicVolume,
                valueLabel: l10n.volumePercent(
                  (current.musicVolume * 100).round(),
                ),
                onChanged: (value) => settings.setMusicVolume(value),
              ),
              ExpansionTile(
                key: const PageStorageKey('custom-sounds'),
                onExpansionChanged: (expanded) {
                  if (expanded) return;
                  if (!_validatingSound) {
                    _stopPreview();
                  } else {
                    // Finish validating the selected file even if the player
                    // closes this section while the decoder is busy.
                    _previewRevision++;
                  }
                },
                initiallyExpanded: GameSoundAction.values.any(
                  (action) => _customSoundPath(action).isNotEmpty,
                ),
                expansionAnimationStyle:
                    current.animationsEnabled &&
                        !MediaQuery.disableAnimationsOf(context)
                    ? null
                    : AnimationStyle.noAnimation,
                leading: const Icon(Icons.library_music_outlined),
                title: Text(l10n.sectionCustomSounds),
                children: [
                  for (final action in GameSoundAction.values)
                    _customSoundTile(context, l10n, action),
                ],
              ),
              _sectionTitle(context, l10n.sectionAppearance),
              for (final code in AppSettings.supportedThemeCodes)
                ListTile(
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        code == activeTheme
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: code == activeTheme
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      _themeSwatch(context, code),
                    ],
                  ),
                  title: Text(_themeName(l10n, code)),
                  selected: code == activeTheme,
                  onTap: _pendingImport == 'background'
                      ? null
                      : () => _selectTheme(context, code),
                ),
              _backgroundPreview(context, l10n, current),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pendingImport == null
                          ? () => _importMedia(context)
                          : null,
                      icon: _importIcon('background', Icons.image_outlined),
                      label: Text(l10n.chooseBackground),
                    ),
                    if (current.customBackgroundPath.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: _pendingImport == 'background'
                            ? null
                            : () => _removeBackground(context),
                        icon: const Icon(Icons.hide_image_outlined),
                        label: Text(l10n.removeBackground),
                      ),
                  ],
                ),
              ),
              _sectionTitle(context, l10n.sectionData),
              ListTile(
                leading: Icon(Icons.bar_chart_rounded, color: scheme.primary),
                title: Text(l10n.statistics),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showStats(context),
              ),
              ListTile(
                enabled: canReset,
                leading: Icon(
                  Icons.delete_outline,
                  color: canReset ? scheme.error : null,
                ),
                title: Text(
                  l10n.resetBest,
                  style: TextStyle(color: canReset ? scheme.error : null),
                ),
                subtitle: Text(l10n.bestValue(game.best)),
                onTap: canReset ? () => _confirmReset(context) : null,
              ),
              _sectionTitle(context, l10n.sectionAbout),
              ListTile(
                leading: Icon(
                  Icons.info_outline,
                  color: scheme.onSurfaceVariant,
                ),
                title: Text(l10n.versionLabel(appVersion)),
              ),
            ],
          ),
        );
      },
    );
  }
}
