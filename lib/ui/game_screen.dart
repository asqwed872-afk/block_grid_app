import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/game_audio.dart';
import '../game/game_controller.dart';
import '../game/models.dart';
import '../game/settings_controller.dart';
import '../l10n/app_localizations.dart';
import 'app_background.dart';
import 'board_view.dart';
import 'new_game_dialog.dart';
import 'run_summary_screen.dart';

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

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _stackKey = GlobalKey();
  final _boardKey = GlobalKey();
  final _slotKeys = [GlobalKey(), GlobalKey(), GlobalKey()];

  // Only the finger that touched the tray first can move or drop a piece.
  ({int pointer, Offset start})? _contact;
  int? _dragSlot;
  Offset? _ghostTopLeft; // in stack coordinates
  PlacementPreview? _preview;
  double _cellSize = 40;
  bool _showPopup = false;
  Timer? _popupTimer;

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
  bool _confirmingRestart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTimer(WidgetsBinding.instance.lifecycleState);
  }

  void _syncTimer(AppLifecycleState? state) {
    _runTimer?.cancel();
    if (state != null && state != AppLifecycleState.resumed) return;
    if (_confirmingRestart || !_c.hasActiveRun || _c.gameOver) return;
    _runTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _c.tickSecond(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _syncTimer(state);
    if (state != AppLifecycleState.resumed) {
      // Discard the preview so a pointer-up after resume cannot place a piece.
      _endDrag(place: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _runTimer?.cancel();
    _popupTimer?.cancel();
    _returnCtrl.dispose();
    super.dispose();
  }

  GameController get _c => widget.controller;

  Offset? _toStackLocal(Offset global) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  void _onDragUpdate(int slot, PointerMoveEvent event) {
    final contact = _contact;
    if (contact == null || event.pointer != contact.pointer) return;
    if (_dragSlot == null &&
        (event.position - contact.start).distance < kTouchSlop) {
      return;
    }
    final piece = _c.tray[slot];
    if (piece == null) return;
    final local = _toStackLocal(event.position);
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
      if (_dragSlot == null) {
        _dragSlot = slot;
        _returnCtrl.stop();
        _returnPiece = null;
        _returnFrom = null;
        _returnTo = null;
        _returnSlot = null;
      }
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
    _contact = null;
    final slot = _dragSlot;
    if (slot == null) return;
    final preview = _preview;
    final fromGhost = _ghostTopLeft;
    setState(() {
      _dragSlot = null;
      _ghostTopLeft = null;
      _preview = null;
    });
    if (!place || preview == null || !preview.valid) {
      if (fromGhost != null) _startReturn(slot, fromGhost);
      return;
    }
    if (_c.place(slot, preview.anchorRow, preview.anchorCol)) {
      _playGameSounds();
      _hapticAfterPlacement();
      _popupTimer?.cancel();
      if (_c.gameOver) {
        _runTimer?.cancel();
        return;
      }
      setState(() => _showPopup = true);
      _popupTimer = Timer(const Duration(milliseconds: 1400), () {
        setState(() => _showPopup = false);
      });
    }
  }

  void _playClick() {
    if (widget.settings.sfxAudible) {
      widget.audio.playClick();
    }
  }

  Future<void> _confirmRestart() async {
    if (_confirmingRestart || _contact != null) return;
    _confirmingRestart = true;
    _runTimer?.cancel();
    _playClick();
    final confirmed = await confirmNewGame(context, _c.score);
    if (!mounted) return;
    _confirmingRestart = false;
    if (confirmed) {
      _startNewGame();
    } else {
      _syncTimer(WidgetsBinding.instance.lifecycleState);
    }
  }

  void _startNewGame() {
    _playClick();
    _popupTimer?.cancel();
    setState(() {
      _returnCtrl.stop();
      _showPopup = false;
      _contact = null;
      _returnPiece = null;
      _returnFrom = null;
      _returnTo = null;
      _returnSlot = null;
      _dragSlot = null;
      _ghostTopLeft = null;
      _preview = null;
    });
    unawaited(_c.newGame());
    _syncTimer(WidgetsBinding.instance.lifecycleState);
  }

  void _returnToMenu() {
    _playClick();
    widget.onMenu?.call();
  }

  void _playGameSounds() {
    if (!widget.settings.sfxAudible) return;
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

  Widget _scoreColumn(String label, int value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, widget.settings]),
      builder: (context, _) {
        if (_c.gameOver) {
          return RunSummaryScreen(
            game: _c,
            animationsEnabled: widget.settings.animationsEnabled,
            onPlayAgain: _startNewGame,
            onMenu: widget.onMenu == null ? null : _returnToMenu,
          );
        }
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
                            children: [
                              _scoreColumn(
                                l10n.score,
                                _c.score,
                                scheme.onSurface,
                              ),
                              const SizedBox(width: 12),
                              _scoreColumn(
                                l10n.best,
                                _c.best,
                                AppVisuals.bestScoreColor(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (widget.onMenu != null) ...[
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: _returnToMenu,
                                    icon: const Icon(
                                      Icons.home_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l10n.backToMenu,
                                      textAlign: TextAlign.center,
                                    ),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _confirmRestart,
                                  icon: const Icon(
                                    Icons.replay_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.restart,
                                    textAlign: TextAlign.center,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
                    top: 108,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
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
                              color: Color(0xFF10212E),
                              fontWeight: FontWeight.bold,
                            ),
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
              ],
            ),
          ),
        );
      },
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
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (event.buttons != kPrimaryButton) return;
          _contact ??= (pointer: event.pointer, start: event.position);
        },
        onPointerMove: (event) => _onDragUpdate(slot, event),
        onPointerUp: (event) {
          if (_contact?.pointer == event.pointer) _endDrag(place: true);
        },
        onPointerCancel: (event) {
          if (_contact?.pointer == event.pointer) _endDrag(place: false);
        },
        // Keep narrow pieces easy to grab without scaling their artwork.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
          child: Center(widthFactor: 1, heightFactor: 1, child: trayChild),
        ),
      ),
    );
  }
}
