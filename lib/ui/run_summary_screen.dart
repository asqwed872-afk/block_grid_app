import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/game_controller.dart';
import '../l10n/app_localizations.dart';
import 'board_view.dart';

/// Replaces the playfield so its actions and drag targets leave the widget tree.
class RunSummaryScreen extends StatelessWidget {
  final GameController game;
  final bool animationsEnabled;
  final VoidCallback onPlayAgain;
  final VoidCallback? onMenu;

  const RunSummaryScreen({
    super.key,
    required this.game,
    required this.animationsEnabled,
    required this.onPlayAgain,
    this.onMenu,
  });

  static const _gold = Color(0xFFFFD570);
  static const _mint = Color(0xFF8ADEC5);
  static const _ink = Color(0xFF10212E);

  Widget _recordBadge(String label) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: _gold,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events_rounded, color: _ink, size: 21),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
    return Center(
      child: animationsEnabled
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              curve: Curves.easeOutBack,
              duration: const Duration(milliseconds: 430),
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: badge,
            )
          : badge,
    );
  }

  String get _time {
    final seconds = game.elapsedSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  void _viewBoard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final board = List<int>.of(game.board);
    final remaining = game.tray.nonNulls.toList();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        scrollable: true,
        title: Text(l10n.gameOver),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.noMoves),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: BoardView(
                board: board,
                size: 288,
                preview: null,
                animationsEnabled: false,
              ),
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final piece in remaining)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: PieceCells(
                        def: piece.def,
                        cellSize: 20,
                        colorIndex: piece.colorIndex,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label, bool compact) => Padding(
    padding: EdgeInsets.symmetric(vertical: compact ? 2 : 8),
    child: Row(
      children: [
        Icon(icon, size: 21, color: _mint),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final compact =
        MediaQuery.sizeOf(context).height -
            MediaQuery.paddingOf(context).vertical <
        640;
    final stats = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.gameOver,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _mint,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
        SizedBox(height: compact ? 0 : 4),
        Semantics(
          header: true,
          child: Text(
            l10n.runSummaryTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 22 : 27,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(height: compact ? 4 : 22),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            l10n.scoreValue(game.score),
            style: TextStyle(
              color: _gold,
              fontSize: compact ? 32 : 39,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        if (game.isNewRecord)
          _recordBadge(l10n.newRecord)
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events_outlined, color: _gold, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.bestValue(game.best),
                  style: const TextStyle(color: Colors.white, fontSize: 17),
                ),
              ),
            ],
          ),
        SizedBox(height: compact ? 8 : 24),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 20,
            vertical: compact ? 4 : 10,
          ),
          decoration: BoxDecoration(
            color: const Color(0x661F4055),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x3394DCCC)),
          ),
          child: Column(
            children: [
              _stat(
                Icons.view_headline_rounded,
                l10n.summaryLines(game.linesCleared),
                compact,
              ),
              _stat(
                Icons.bolt_rounded,
                game.maxCombo >= 2
                    ? l10n.summaryMaxCombo(game.maxCombo)
                    : l10n.summaryNoCombo,
                compact,
              ),
              _stat(Icons.timer_outlined, l10n.summaryTime(_time), compact),
              _stat(
                Icons.grid_view_rounded,
                l10n.summaryPieces(game.piecesPlaced),
                compact,
              ),
              if (game.tray.any((piece) => piece != null)) ...[
                Divider(
                  height: compact ? 6 : 16,
                  color: const Color(0x3394DCCC),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: _mint),
                  onPressed: () => _viewBoard(context),
                  icon: const Icon(Icons.grid_on_rounded, size: 19),
                  label: Text(l10n.viewBoard, textAlign: TextAlign.center),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    final actions = <Widget>[
      SizedBox(height: compact ? 10 : 24),
      FilledButton.icon(
        onPressed: onPlayAgain,
        icon: const Icon(Icons.replay_rounded),
        label: Text(l10n.playAgain, textAlign: TextAlign.center),
        style: FilledButton.styleFrom(
          minimumSize: Size(0, compact ? 48 : 54),
          backgroundColor: _gold,
          foregroundColor: _ink,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      if (onMenu != null) ...[
        SizedBox(height: compact ? 0 : 6),
        TextButton.icon(
          onPressed: onMenu,
          icon: const Icon(Icons.home_outlined, size: 20),
          label: Text(l10n.backToMenu, textAlign: TextAlign.center),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
          ),
        ),
      ],
    ];
    final summary = LayoutBuilder(
      builder: (context, constraints) {
        // Keep both actions within reach when a long stat wraps. Very short
        // windows and enlarged controls can scroll the entire page instead.
        final pinActions =
            constraints.maxHeight >= 280 &&
            constraints.maxWidth >= 260 &&
            MediaQuery.textScalerOf(context).scale(16) <= 24;
        final content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pinActions)
              Flexible(child: SingleChildScrollView(child: stats))
            else
              stats,
            ...actions,
          ],
        );
        return pinActions ? content : SingleChildScrollView(child: content);
      },
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _ink,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A3D4A), _ink, Color(0xFF0B171F)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 16 : 24,
                  vertical: compact ? 6 : 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: animationsEnabled
                      ? TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                          builder: (context, t, child) => Opacity(
                            opacity: t,
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - t)),
                              child: child,
                            ),
                          ),
                          child: summary,
                        )
                      : summary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
