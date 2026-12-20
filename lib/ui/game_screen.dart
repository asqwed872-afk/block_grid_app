import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/game_audio.dart';
import '../game/game_controller.dart';
import '../game/models.dart';
import '../game/settings_controller.dart';
import '../l10n/app_localizations.dart';
import 'app_background.dart';
import 'board_view.dart';

// Ghost is drawn this far above the finger so the finger never hides the target.
const _ghostLift = 80.0;

double _easeOut(double t) => 1 - pow(1 - t, 3).toDouble();

class GameScreen extends StatefulWidget {
  final GameController controller;
  final AppSettingsController settings;
  final GameAudio audio;
  final VoidCallback? onMenu;
  const GameScreen({
    super.key,
    required this.controller,
    required this.settings,
    this.audio = const NoopGameAudio(),
    this.onMenu,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  final _stackKey = GlobalKey();
  final _boardKey = GlobalKey();
  final _slotKeys = [GlobalKey(), GlobalKey(), GlobalKey()];

  int? _dragSlot;
  Offset? _ghostTopLeft; // in stack coordinates
  PlacementPreview? _preview;
  double _cellSize = 40;
  bool _showPopup = false;
  int _popupId = 0;

  // Invalid-return animation: ghost shrinks back into its tray slot.
  late final AnimationController _returnCtrl =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 200),
        )
        ..addListener(() => setState(() {}))
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() {
              _returnPiece = null;
              _returnFrom = null;
              _returnTo = null;
              _returnSlot = null;
            });
          }
        });
  TrayPiece? _returnPiece;
  Offset? _returnFrom;
  Offset? _returnTo;
  int? _returnSlot;
  double _returnTrayCell = 30;
  Timer? _runTimer;

  @override
  void initState() {
    super.initState();
    _runTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _c.tickSecond();
    });
  }

  @override
  void dispose() {
    _runTimer?.cancel();
    _returnCtrl.dispose();
    super.dispose();
  }

  GameController get _c => widget.controller;

  Offset? _toStackLocal(Offset global) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final slot = _dragSlot;
    if (slot == null) return;
    final piece = _c.tray[slot];
    if (piece == null) return;
    final local = _toStackLocal(details.globalPosition);
    final boardBox = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (local == null || boardBox == null) return;

    final ghost = Offset(
      local.dx - piece.def.width * _cellSize / 2,
      local.dy - piece.def.height * _cellSize - _ghostLift,
    );
    final boardOrigin = _toStackLocal(boardBox.localToGlobal(Offset.zero));
    if (boardOrigin == null) return;

    final anchorCol = ((ghost.dx - boardOrigin.dx) / _cellSize).round();
    final anchorRow = ((ghost.dy - boardOrigin.dy) / _cellSize).round();

    setState(() {
      _ghostTopLeft = ghost;
      _preview = _c.previewAt(slot, anchorRow, anchorCol);
    });
  }

  double _trayCellFor(TrayPiece piece, double slotWidth) => min(
    34.0,
    min((slotWidth - 20) / piece.def.width, 108 / piece.def.height),
  );

  void _startReturn(int slot, Offset from) {
    if (!widget.settings.animationsEnabled) return;
    final piece = _c.tray[slot];
    final slotBox =
        _slotKeys[slot].currentContext?.findRenderObject() as RenderBox?;
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (piece == null || slotBox == null || stackBox == null) {
      return;
    }
    final trayCell = _trayCellFor(piece, stackBox.size.width / 3);
    final center = stackBox.globalToLocal(
      slotBox.localToGlobal(
        Offset(slotBox.size.width / 2, slotBox.size.height / 2),
      ),
    );
    final to = Offset(
      center.dx - piece.def.width * trayCell / 2,
      center.dy - piece.def.height * trayCell / 2,
    );
    setState(() {
      _returnPiece = piece;
      _returnFrom = from;
      _returnTo = to;
      _returnSlot = slot;
      _returnTrayCell = trayCell;
    });
    _returnCtrl
      ..reset()
      ..forward();
  }

  void _endDrag({required bool place}) {
    final slot = _dragSlot;
    final preview = _preview;
    final fromGhost = _ghostTopLeft;
    setState(() {
      _dragSlot = null;
      _ghostTopLeft = null;
      _preview = null;
    });
    if (!place || slot == null || preview == null || !preview.valid) {
      if (slot != null && fromGhost != null) _startReturn(slot, fromGhost);
      return;
    }
    if (_c.place(slot, preview.anchorRow, preview.anchorCol)) {
      _playGameSounds();
      _hapticAfterPlacement();
      final id = ++_popupId;
      setState(() => _showPopup = true);
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 1400), () {
          if (mounted && _popupId == id) setState(() => _showPopup = false);
        }),
      );
    }
  }

  void _playClick() {
    if (widget.settings.sfxEnabled) {
      widget.audio.playClick();
    }
  }

  void _startNewGame() {
    _playClick();
    setState(() {
      _popupId++;
      _returnCtrl.stop();
      _showPopup = false;
      _returnPiece = null;
      _returnFrom = null;
      _returnTo = null;
      _returnSlot = null;
      _dragSlot = null;
      _ghostTopLeft = null;
      _preview = null;
    });
    unawaited(_c.newGame());
  }

  void _playGameSounds() {
    if (!widget.settings.sfxEnabled) return;
    widget.audio.playPlace();
    if (_c.lastLines > 0) {
      widget.audio.playClear();
    }
    if (_c.lastMultiplier >= 2) {
      widget.audio.playCombo(_c.lastMultiplier);
    }
    if (_c.gameOver) {
      widget.audio.playLose();
    }
  }

  void _hapticAfterPlacement() {
    if (!widget.settings.hapticsEnabled) return;
    if (_c.gameOver) {
      unawaited(HapticFeedback.heavyImpact());
    } else if (_c.lastLines > 0) {
      unawaited(HapticFeedback.mediumImpact());
    } else {
      unawaited(HapticFeedback.selectionClick());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, widget.settings]),
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Stack(
              key: _stackKey,
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.score,
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${_c.score}',
                                      style: TextStyle(
                                        color: scheme.onSurface,
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.best,
                                      style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${_c.best}',
                                      style: TextStyle(
                                        color: AppVisuals.bestScoreColor(context),
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton(
                                onPressed: _startNewGame,
                                child: Text(l10n.restart),
                              ),
                            ],
                          ),
                          if (widget.onMenu != null && !_c.gameOver)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () {
                                  _playClick();
                                  widget.onMenu!();
                                },
                                icon: const Icon(Icons.home_outlined, size: 18),
                                label: Text(l10n.backToMenu),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final size = min(
                            constraints.maxWidth - 16,
                            min(
                              constraints.maxHeight - 8,
                              constraints.maxWidth,
                            ),
                          );
                          _cellSize = size / 8;
                          return Center(
                            child: BoardView(
                              key: _boardKey,
                              board: _c.board,
                              size: size,
                              preview: _preview,
                              placedCells: _c.lastPlacedCells,
                              clearedRows: _c.lastClearedRows,
                              clearedCols: _c.lastClearedCols,
                              placementSeq: _c.placementSeq,
                              animationsEnabled:
                                  widget.settings.animationsEnabled,
                              previewLinesEnabled:
                                  widget.settings.previewLinesEnabled,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      height: 132,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final slotWidth = constraints.maxWidth / 3;
                          return Row(
                            children: [
                              for (var slot = 0; slot < 3; slot++)
                                Expanded(
                                  child: Center(
                                    child: _traySlot(slot, slotWidth),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
                if (_showPopup && _c.lastGained > 0)
                  Positioned(
                    top: 84,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _c.lastMultiplier >= 2
                              ? '+${_c.lastGained}  ${l10n.comboLabel(_c.lastMultiplier)}'
                              : '+${_c.lastGained}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_dragSlot != null &&
                    _ghostTopLeft != null &&
                    _c.tray[_dragSlot!] != null)
                  Positioned(
                    left: _ghostTopLeft!.dx,
                    top: _ghostTopLeft!.dy,
                    child: IgnorePointer(
                      child: PieceCells(
                        def: _c.tray[_dragSlot!]!.def,
                        cellSize: _cellSize,
                        colorIndex: _c.tray[_dragSlot!]!.colorIndex,
                        opacity: 0.9,
                      ),
                    ),
                  ),
                if (_returnPiece != null &&
                    _returnFrom != null &&
                    _returnTo != null)
                  Positioned(
                    left: Offset.lerp(
                      _returnFrom,
                      _returnTo,
                      _easeOut(_returnCtrl.value),
                    )!.dx,
                    top: Offset.lerp(
                      _returnFrom,
                      _returnTo,
                      _easeOut(_returnCtrl.value),
                    )!.dy,
                    child: IgnorePointer(
                      child: PieceCells(
                        def: _returnPiece!.def,
                        cellSize:
                            _cellSize +
                            (_returnTrayCell - _cellSize) *
                                _easeOut(_returnCtrl.value),
                        colorIndex: _returnPiece!.colorIndex,
                        opacity: 0.9,
                      ),
                    ),
                  ),
                if (_c.gameOver)
                  Positioned.fill(
                    child: widget.settings.animationsEnabled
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
                            child: _gameOverOverlay(l10n),
                          )
                        : _gameOverOverlay(l10n),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _summaryRow(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 15),
    ),
  );

  Widget _gameOverOverlay(AppLocalizations l10n) {
    final accent = Colors.amber.shade300;
    return ColoredBox(
      color: const Color(0xE60B141C),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF183247), Color(0xFF10212E)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.gameOver,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xB3FFFFFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.runSummaryTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l10n.scoreValue(_c.score),
                    style: TextStyle(
                      color: accent,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.bestValue(_c.best),
                    style: const TextStyle(
                      color: Color(0xE6FFFFFF),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(height: 1, color: const Color(0x33FFFFFF)),
                  const SizedBox(height: 12),
                  _summaryRow(l10n.summaryLines(_c.linesCleared)),
                  _summaryRow(l10n.summaryMaxCombo(_c.maxCombo)),
                  _summaryRow(l10n.summaryTime(_formatTime(_c.elapsedSeconds))),
                  _summaryRow(l10n.summaryPieces(_c.piecesPlaced)),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _startNewGame,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        backgroundColor: accent,
                        foregroundColor: const Color(0xFF10212E),
                        textStyle: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: Text(l10n.playAgain),
                    ),
                  ),
                  if (widget.onMenu != null)
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          _playClick();
                          widget.onMenu!();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xE6FFFFFF),
                          minimumSize: const Size(0, 46),
                        ),
                        child: Text(l10n.backToMenu),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _traySlot(int slot, double slotWidth) {
    final piece = _c.tray[slot];
    if (piece == null) return const SizedBox.shrink();
    final cell = _trayCellFor(piece, slotWidth);
    final playable = _c.gameOver ? false : _c.isTrayPlayable(slot);
    final dimmed = _dragSlot == slot || _returnSlot == slot;
    final opacity = dimmed ? 0.3 : (playable ? 1.0 : 0.35);
    final pieceWidget = PieceCells(
      def: piece.def,
      cellSize: cell,
      colorIndex: piece.colorIndex,
    );
    // New-tray settle: fade/slide in, staggered by slot (60 ms steps,
    // 150 ms each). Keyed by traySeq so only a fresh deal replays it.
    final delayMs = slot * 60;
    final totalMs = delayMs + 150;
    final Widget trayChild;
    if (widget.settings.animationsEnabled) {
      trayChild = TweenAnimationBuilder<double>(
        key: ValueKey('tray-${_c.traySeq}-$slot-${piece.def.id}'),
        tween: Tween(begin: 0.0, end: 1.0),
        curve: Interval(delayMs / totalMs, 1, curve: Curves.easeOut),
        duration: Duration(milliseconds: totalMs),
        builder: (context, t, child) => Opacity(
          opacity: t * opacity,
          child: Transform.translate(
            offset: Offset(0, 6 * (1 - t)),
            child: child,
          ),
        ),
        child: pieceWidget,
      );
    } else {
      trayChild = Opacity(opacity: opacity, child: pieceWidget);
    }
    return KeyedSubtree(
      key: _slotKeys[slot],
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => setState(() {
          _dragSlot = slot;
          _returnCtrl.stop();
          _returnPiece = null;
          _returnFrom = null;
          _returnTo = null;
          _returnSlot = null;
        }),
        onPanUpdate: _onDragUpdate,
        onPanEnd: (_) => _endDrag(place: true),
        onPanCancel: () => _endDrag(place: false),
        child: trayChild,
      ),
    );
  }
}
