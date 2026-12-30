import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio/audioplayers_game_audio.dart';
import 'audio/game_audio.dart';
import 'game/best_score_store.dart';
import 'game/difficulty_adjuster.dart';
import 'game/game_controller.dart';
import 'game/game_snapshot.dart';
import 'game/player_stats.dart';
import 'game/settings_controller.dart';
import 'game/settings_store.dart';
import 'l10n/app_localizations.dart';
import 'services/media_import_service.dart';
import 'ui/app_background.dart';
import 'ui/game_screen.dart';
import 'ui/menu_screen.dart';
import 'ui/save_warning.dart';
import 'ui/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final controller = GameController(
    store: SharedPrefsBestScoreStore(),
    statsStore: PlayerStatsStore(),
    gameStore: SharedPrefsGameSnapshotStore(),
    rng: Random.secure(),
  );
  final settings = AppSettingsController(
    store: SharedPrefsSettingsStore(),
    deleteUnusedCopy: const MediaImportService().deleteOwnedCopy,
  );
  runApp(
    GameStartup(
      app: BlockGridApp(
        controller: controller,
        settings: settings,
        audio: AssetGameAudio(),
      ),
    ),
  );
}

/// Keep the menu and background saves inactive until local data is readable.
class GameStartup extends StatefulWidget {
  const GameStartup({super.key, required this.app});

  final BlockGridApp app;

  @override
  State<GameStartup> createState() => _GameStartupState();
}

class _GameStartupState extends State<GameStartup> {
  late Future<bool> _loading;
  Timer? _splashTimeout;

  @override
  void initState() {
    super.initState();
    // Skip a one-frame spinner on fast reads. Slow storage must still show
    // progress, and a failed read must always reveal the retry screen.
    WidgetsBinding.instance.deferFirstFrame();
    _splashTimeout = Timer(const Duration(milliseconds: 350), _releaseSplash);
    _loading = _load().whenComplete(_releaseSplash);
  }

  void _releaseSplash() {
    if (_splashTimeout == null) return;
    _splashTimeout!.cancel();
    _splashTimeout = null;
    WidgetsBinding.instance.allowFirstFrame();
  }

  @override
  void dispose() {
    _releaseSplash();
    super.dispose();
  }

  Future<bool> _load() async {
    final app = widget.app;
    try {
      await Future.wait([
        app.settings.load(),
        app.controller.loadBest(),
        app.controller.loadStats(),
      ]);
      await app.controller.loadSavedGame();
      return true;
    } on Exception {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _loading;
    return FutureBuilder<bool>(
      future: attempt,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Directionality(
            textDirection: TextDirection.ltr,
            child: ColoredBox(
              color: AppVisuals.darkSurface,
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF8ADEC5)),
              ),
            ),
          );
        }
        if (snapshot.data == true) return widget.app;
        final settings = widget.app.settings;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: settings.locale,
          theme: AppVisuals.themeFor(settings.settings),
          home: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return Scaffold(
                backgroundColor: Theme.of(context).colorScheme.surface,
                body: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.storage_rounded, size: 44),
                          const SizedBox(height: 16),
                          Text(
                            l10n.loadFailed,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: () {
                              // Ignore a second tap before the next frame.
                              if (_loading != attempt) return;
                              setState(() {
                                _loading = _load();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.retrySave),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class BlockGridApp extends StatefulWidget {
  final GameController controller;
  final AppSettingsController settings;
  final GameAudio audio;

  const BlockGridApp({
    super.key,
    required this.controller,
    required this.settings,
    this.audio = const NoopGameAudio(),
  });

  @override
  State<BlockGridApp> createState() => _BlockGridAppState();
}

class _BlockGridAppState extends State<BlockGridApp>
    with WidgetsBindingObserver {
  bool _inBackground = false;
  late AppSettings _appearance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appearance = widget.settings.settings;
    widget.settings.addListener(_syncSettings);
    final state = WidgetsBinding.instance.lifecycleState;
    _inBackground = state != null && state != AppLifecycleState.resumed;
    if (_inBackground) unawaited(widget.audio.pauseMusic());
    unawaited(widget.audio.applySettings(widget.settings.settings));
  }

  void _syncSettings() {
    final current = widget.settings.settings;
    // Audio sliders update live. Only the locale, theme and photo affect the
    // MaterialApp and system bars. Screens listen to their own settings.
    if (current.themeCode != _appearance.themeCode ||
        current.customBackgroundPath != _appearance.customBackgroundPath ||
        current.localeCode != _appearance.localeCode) {
      setState(() => _appearance = current);
    }
    unawaited(widget.audio.applySettings(current));
  }

  @override
  void didUpdateWidget(covariant BlockGridApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings != widget.settings) {
      oldWidget.settings.removeListener(_syncSettings);
      widget.settings.addListener(_syncSettings);
    }
    if (oldWidget.audio != widget.audio) {
      unawaited(oldWidget.audio.dispose());
      if (_inBackground) unawaited(widget.audio.pauseMusic());
    }
    if (oldWidget.audio != widget.audio ||
        oldWidget.settings != widget.settings) {
      _appearance = widget.settings.settings;
      unawaited(widget.audio.applySettings(_appearance));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Android usually emits inactive, hidden and paused for a single exit.
    final background = state != AppLifecycleState.resumed;
    if (_inBackground == background) return;
    _inBackground = background;
    if (background) {
      unawaited(widget.audio.pauseMusic());
      unawaited(widget.controller.saveCurrentGame());
      unawaited(widget.settings.persist());
    } else {
      unawaited(widget.audio.resumeMusic());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settings.removeListener(_syncSettings);
    unawaited(widget.audio.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _appearance;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: widget.settings.locale,
      debugShowCheckedModeBanner: false,
      theme: AppVisuals.themeFor(current),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppVisuals.systemUiOverlayStyle(current),
        child: AppBackground(
          settings: current,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: AppRoot(
        controller: widget.controller,
        settings: widget.settings,
        audio: widget.audio,
      ),
    );
  }
}

/// The menu can resume the current run or replace it with a new one.
class AppRoot extends StatefulWidget {
  final GameController controller;
  final AppSettingsController settings;
  final GameAudio audio;

  const AppRoot({
    super.key,
    required this.controller,
    required this.settings,
    this.audio = const NoopGameAudio(),
  });

  @override
  State<AppRoot> createState() => _AppRootState();
}

AdaptiveDifficulty _parseDifficulty(String code) =>
    AdaptiveDifficulty.values.firstWhere(
      (level) => level.name == code,
      orElse: () => AdaptiveDifficulty.off,
    );

class _AppRootState extends State<AppRoot> {
  bool _inMenu = true;

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_syncDifficulty);
    _syncDifficulty();
  }

  @override
  void didUpdateWidget(covariant AppRoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings != widget.settings) {
      oldWidget.settings.removeListener(_syncDifficulty);
      widget.settings.addListener(_syncDifficulty);
    }
    _syncDifficulty();
  }

  @override
  void dispose() {
    widget.settings.removeListener(_syncDifficulty);
    super.dispose();
  }

  void _syncDifficulty() {
    widget.controller.setDifficultyLevel(
      _parseDifficulty(widget.settings.adaptiveDifficulty),
    );
  }

  void _returnToMenu() {
    if (_inMenu) return;
    widget.controller.setClockRunning(false);
    unawaited(widget.controller.saveCurrentGame());
    setState(() => _inMenu = true);
  }

  void _enterGame({required bool restart}) {
    // Two taps can arrive before Flutter replaces the menu.
    if (!_inMenu) return;
    setState(() => _inMenu = false);
    if (restart) unawaited(widget.controller.newGame());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.controller, widget.settings]),
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final warning = widget.controller.saveFailed
            ? l10n.saveFailed
            : widget.controller.bestSaveFailed
            ? l10n.bestSaveFailed
            : widget.controller.statsSaveFailed
            ? l10n.statsSaveFailed
            : widget.settings.saveFailed
            ? l10n.settingsSaveFailed
            : null;
        return Column(
          children: [
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: warning != null,
                child: _currentScreen(context),
              ),
            ),
            if (warning != null)
              SaveWarning(
                message: warning,
                onRetry: () {
                  unawaited(widget.controller.retrySave());
                  if (widget.settings.saveFailed) {
                    unawaited(widget.settings.persist());
                  }
                },
              ),
          ],
        );
      },
    );
  }

  Widget _currentScreen(BuildContext context) {
    if (_inMenu) {
      return MenuScreen(
        best: widget.controller.best,
        audio: widget.audio,
        sfxEnabled: widget.settings.sfxAudible,
        hasSavedGame: widget.controller.canContinue,
        savedBoard: widget.controller.canContinue
            ? widget.controller.board
            : null,
        savedScore: widget.controller.score,
        onContinue: widget.controller.canContinue
            ? () => _enterGame(restart: false)
            : null,
        onPlay: () => _enterGame(restart: true),
        onSettings: () {
          if (!_inMenu) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SettingsScreen(
                game: widget.controller,
                settings: widget.settings,
                audio: widget.audio,
              ),
            ),
          );
        },
      );
    }
    return GameScreen(
      controller: widget.controller,
      settings: widget.settings,
      audio: widget.audio,
      onMenu: _returnToMenu,
    );
  }
}
