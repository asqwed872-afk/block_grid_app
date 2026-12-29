import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../audio/game_audio.dart';
import '../game/game_config.dart';
import '../l10n/app_localizations.dart';
import 'app_background.dart';
import 'board_view.dart';
import 'how_to_play_dialog.dart';
import 'new_game_dialog.dart';

typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Minimal start screen: title, Play, best score if any, support and settings.
class MenuScreen extends StatelessWidget {
  final int best;
  final VoidCallback onPlay;
  final VoidCallback onSettings;
  final VoidCallback? onContinue;
  final bool hasSavedGame;
  final int savedScore;
  final List<int>? savedBoard;
  final GameAudio audio;
  final bool sfxEnabled;
  final UrlOpener? openUrl;

  const MenuScreen({
    super.key,
    required this.best,
    required this.onPlay,
    required this.onSettings,
    this.onContinue,
    this.hasSavedGame = false,
    this.savedScore = 0,
    this.savedBoard,
    this.audio = const NoopGameAudio(),
    this.sfxEnabled = true,
    this.openUrl,
  });

  void _click() {
    if (sfxEnabled) {
      audio.playClick();
    }
  }

  void _showRules(BuildContext context) {
    _click();
    showDialog<void>(context: context, builder: (_) => const HowToPlayDialog());
  }

  Future<void> _openSupport(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    bool opened;
    try {
      opened = await (openUrl ?? _launchExternal)(Uri.parse(supportUrl));
    } catch (_) {
      opened = false;
    }
    if (!context.mounted || opened) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.supportError)));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _menu);

  Widget _menu(BuildContext context, BoxConstraints bounds) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final board = savedBoard;
    final resume = hasSavedGame && onContinue != null;
    // The save warning takes space outside this screen.
    final padding = MediaQuery.paddingOf(context);
    final height = bounds.maxHeight - padding.vertical;
    final width = bounds.maxWidth - padding.horizontal;
    final compact = height < 600 || width < 310;
    final side = compact ? 20.0 : 32.0;
    final contentWidth = width - 2 * side;
    final inlineRules = (!resume && best == 0) || contentWidth < 176;
    final preferredSize = compact ? (height - 350).clamp(80.0, 130.0) : 140.0;
    // Reserve room on both sides to keep the board centered next to Help.
    final logoSize = (contentWidth - (inlineRules ? 0 : 96)).clamp(
      0.0,
      preferredSize,
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: side,
              vertical: compact ? 10 : 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    if (resume &&
                        board != null &&
                        board.any((cell) => cell >= 0))
                      ExcludeSemantics(
                        child: BoardView(
                          board: board,
                          size: logoSize,
                          preview: null,
                          animationsEnabled: false,
                        ),
                      )
                    else
                      SizedBox(
                        width: logoSize,
                        child: GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          children: [
                            for (var i = 0; i < 9; i++)
                              if (i == 4)
                                const SizedBox.shrink() // hollow center
                              else
                                Container(
                                  decoration: BoxDecoration(
                                    color: BoardPalette.of(context).piece(i),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    if (!inlineRules)
                      Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          tooltip: l10n.howToPlay,
                          icon: const Icon(Icons.help_outline_rounded),
                          onPressed: () => _showRules(context),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 4 : 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.appTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: compact ? 28 : 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: compact ? 12 : 32),
                if (resume) ...[
                  FilledButton(
                    onPressed: () {
                      _click();
                      onContinue!();
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(220, 56),
                      textStyle: const TextStyle(fontSize: 20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.resume, textAlign: TextAlign.center),
                        Text(
                          l10n.scoreValue(savedScore),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: compact ? 6 : 12),
                  OutlinedButton(
                    key: const ValueKey('new-game'),
                    onPressed: () async {
                      _click();
                      if (await confirmNewGame(context, savedScore) &&
                          context.mounted) {
                        onPlay();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.onSurface,
                      minimumSize: Size(220, compact ? 48 : 56),
                      textStyle: const TextStyle(fontSize: 20),
                    ),
                    child: Text(l10n.newGame, textAlign: TextAlign.center),
                  ),
                ] else
                  FilledButton(
                    onPressed: () {
                      _click();
                      onPlay();
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(220, 56),
                      textStyle: const TextStyle(fontSize: 20),
                    ),
                    child: Text(l10n.play),
                  ),
                if (inlineRules) ...[
                  SizedBox(height: compact ? 2 : 8),
                  TextButton.icon(
                    onPressed: () => _showRules(context),
                    icon: const Icon(Icons.help_outline_rounded, size: 20),
                    label: Text(l10n.howToPlay, textAlign: TextAlign.center),
                  ),
                ],
                if (best > 0) ...[
                  SizedBox(height: compact ? 8 : 20),
                  Text(
                    l10n.bestValue(best),
                    style: TextStyle(
                      color: AppVisuals.bestScoreColor(context),
                      fontSize: 18,
                    ),
                  ),
                ],
                SizedBox(
                  height: compact
                      ? 12
                      : inlineRules
                      ? 16
                      : 32,
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    _click();
                    _openSupport(context);
                  },
                  icon: const Icon(Icons.favorite, size: 18),
                  label: Text(l10n.supportAuthor, textAlign: TextAlign.center),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                    minimumSize: const Size(220, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
                SizedBox(height: compact ? 6 : 12),
                OutlinedButton.icon(
                  onPressed: () {
                    _click();
                    onSettings();
                  },
                  icon: const Icon(Icons.settings, size: 18),
                  label: Text(l10n.settings, textAlign: TextAlign.center),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                    minimumSize: const Size(220, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
