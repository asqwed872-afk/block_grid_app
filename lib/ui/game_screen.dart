import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/game_audio.dart';
import '../game/game_controller.dart';
import '../game/game_config.dart';
import '../game/models.dart';
import '../game/settings_controller.dart';
import '../l10n/app_localizations.dart';
import 'app_background.dart';
import 'board_view.dart';
import 'new_game_dialog.dart';
import 'run_summary_screen.dart';

const _minLift = 28.0;
const _cancelMargin = 12.0;

double _easeOut(double t) => 1 - pow(1 - t, 3).toDouble();

enum _Popup { points, clear, noSpace }

class GameScreen extends StatefulWidget {
  // Keep the bottom row reachable above the tray center, even on short
  // screens. Half a cell accounts for snapping to the nearest anchor.
  static double dragLift(double gapToTrayCenter, double cell) =>
      (gapToTrayCenter - cell / 2 - _cancelMargin).clamp(_minLift, 80.0);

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
  final _ghostTopLeft = ValueNotifier(Offset.zero); // in stack coordinates
  PlacementPreview? _preview;
  bool _previewIncludesLines = true;
  Rect? _previewBoard;
  double get _dragOpacity {
    final preview = _preview;
    if (preview == null) return 0.9;
    if (preview.valid) return 0.38;
    final overlapsBoard = preview.cells.any(
      (cell) =>
          cell.$1 >= 0 &&
          cell.$1 < GameConfig.boardSize &&
          cell.$2 >= 0 &&
          cell.$2 < GameConfig.boardSize,
    );
    return overlapsBoard ? 0.2 : 0.9;
  }

  double _cellSize = 40;
  double _ghostLift = 80;
  double _trayHeight = 132;
  _Popup? _popup;
  Timer? _popupTimer;

  // Invalid-return animation: ghost shrinks back into its tray slot.
  late final AnimationController _returnCtrl =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      )..addStatusListener((status) {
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
  bool _confirmingRestart = false;
  bool _routeActive = true;
  bool _windowFits = true;
  late int _entryPlacement;
  bool _recordAtEntry = false;
  int? _resumedTray;
  List<bool>? _trayAvailability;
  List<bool> get _playable => _trayAvailability ??= List.generate(
    _c.tray.length,
    _c.isTrayPlayable,
    growable: false,
  );

  // Pointer movement changes only the preview, never which pieces fit.
  void _invalidateTray() => _trayAvailability = null;

  void _rememberEntry() {
    // Continue shows the existing position. Only subsequent moves and deals
    // should replay effects, even when resuming from the in-memory controller.
    _entryPlacement = _c.placementSeq;
    _recordAtEntry = _c.isNewRecord;
    _resumedTray = _c.piecesPlaced > 0 ? _c.traySeq : null;
  }

  @override
  void initState() {
    super.initState();
    _rememberEntry();
    _c.addListener(_invalidateTray);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Error details and other dialogs can cover the board without pausing
    // the Android activity.
    _routeActive = ModalRoute.isCurrentOf(context) ?? true;
    if (!_routeActive) _discardGesture();
    _syncTimer(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didUpdateWidget(covariant GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.setClockRunning(false);
      oldWidget.controller.removeListener(_invalidateTray);
      _c.addListener(_invalidateTray);
      _invalidateTray();
      _rememberEntry();
      _syncTimer(WidgetsBinding.instance.lifecycleState);
    }
  }

  void _syncTimer(AppLifecycleState? state) {
    _c.setClockRunning(
      _routeActive &&
          _windowFits &&
          !_confirmingRestart &&
          (state == null || state == AppLifecycleState.resumed),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _syncTimer(state);
    if (state != AppLifecycleState.resumed) {
      _discardGesture();
    }
  }

  @override
  void didChangeMetrics() {
    // A window resize makes both the last anchor and return coordinates stale.
    _discardGesture();
  }

  void _discardGesture() {
    if (_contact == null && _returnPiece == null) return;
    setState(_clearGesture);
  }

  void _clearGesture() {
    _contact = null;
    _dragSlot = null;
    _preview = null;
    _stopReturn();
  }

  void _stopReturn() {
    _returnCtrl.stop();
    _returnPiece = null;
    _returnFrom = null;
    _returnTo = null;
    _returnSlot = null;
  }

  @override
  void dispose() {
    _contact = null;
    _c.removeListener(_invalidateTray);
    WidgetsBinding.instance.removeObserver(this);
    _c.setClockRunning(false);
    _popupTimer?.cancel();
    _ghostTopLeft.dispose();
    _returnCtrl.dispose();
    super.dispose();
  }

  GameController get _c => widget.controller;
  bool get _animationsEnabled =>
      widget.settings.animationsEnabled &&
      !MediaQuery.disableAnimationsOf(context);

  Offset? _toStackLocal(Offset global) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  void _onDragUpdate(int slot, PointerMoveEvent event) {
    final contact = _contact;
    if (contact == null || event.pointer != contact.pointer) return;
    // On small boards the last row can be closer than the normal drag
    // threshold. Keep the tray's cancellation margin for incidental motion.
    final threshold = _cellSize.clamp(_cancelMargin, kTouchSlop);
    if (_dragSlot == null &&
        (event.position - contact.start).distance < threshold) {
      return;
    }
    final piece = _c.tray[slot];
    if (piece == null) return;
    final local = _toStackLocal(event.position);
    final boardBox = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (local == null || boardBox == null || _cellSize <= 0) return;

    final ghost = Offset(
      local.dx - piece.def.width * _cellSize / 2,
      local.dy - piece.def.height * _cellSize - _ghostLift,
    );
    final globalOrigin = boardBox.localToGlobal(Offset.zero);
    final boardOrigin = _toStackLocal(globalOrigin);
    if (boardOrigin == null) return;

    final anchorCol = ((ghost.dx - boardOrigin.dx) / _cellSize).round();
    final anchorRow = ((ghost.dy - boardOrigin.dy) / _cellSize).round();
    _previewBoard = globalOrigin & boardBox.size;

    // The piece follows every pointer move. Only a new cell needs a preview.
    _ghostTopLeft.value = ghost;
    if (_dragSlot == slot &&
        _preview?.anchorRow == anchorRow &&
        _preview?.anchorCol == anchorCol) {
      return;
    }
    setState(() {
      if (_dragSlot == null) {
        _dragSlot = slot;
        _popupTimer?.cancel();
        _popup = null;
        _stopReturn();
      }
      _updatePreview(slot, anchorRow, anchorCol);
    });
  }

  void _updatePreview(int slot, int row, int col) {
    _previewIncludesLines = widget.settings.previewLinesEnabled;
    _preview = _c.previewAt(
      slot,
      row,
      col,
      includeLines: _previewIncludesLines,
    );
  }

  double _trayCellFor(TrayPiece piece, double slotWidth) => min(
    _cellSize.clamp(18.0, 34.0),
    min(
      (slotWidth - 20) / piece.def.width,
      min(108.0, _trayHeight - 12) / piece.def.height,
    ),
  );

  void _startReturn(int slot, Offset from) {
    if (!_animationsEnabled) return;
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

  void _showPopup(_Popup popup) {
    _popupTimer?.cancel();
    setState(() => _popup = popup);
    _popupTimer = Timer(const Duration(milliseconds: 1400), () {
      setState(() => _popup = null);
    });
  }

  void _endDrag({required bool place}) {
    _contact = null;
    final slot = _dragSlot;
    if (slot == null) return;
    final preview = _preview;
    final fromGhost = _ghostTopLeft.value;
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    // A save warning can resize the board between the last move and release.
    final sameBoard =
        box != null &&
        _previewBoard == (box.localToGlobal(Offset.zero) & box.size);
    setState(() {
      _dragSlot = null;
      _preview = null;
    });
    if (!place || !sameBoard || preview == null || !preview.valid) {
      _startReturn(slot, fromGhost);
      return;
    }
    if (_c.place(slot, preview.anchorRow, preview.anchorCol)) {
      _playGameSounds();
      _hapticAfterPlacement();
      if (!_c.gameOver) {
        _showPopup(
          _c.lastLines > 0 && _animationsEnabled ? _Popup.clear : _Popup.points,
        );
      }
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
    _c.setClockRunning(false);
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
    _recordAtEntry = false;
    _playClick();
    _popupTimer?.cancel();
    _discardGesture();
    setState(() => _popup = null);
    unawaited(_c.newGame());
    _syncTimer(WidgetsBinding.instance.lifecycleState);
  }

  void _returnToMenu() {
    // Both releases can arrive before the menu replaces this screen.
    _discardGesture();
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

  bool get _pointsOnBoard =>
      _popup == _Popup.clear && _dragSlot == null && _animationsEnabled;

  Widget _clearPoints(double size) {
    double axis(Set<int> lines) {
      if (lines.isEmpty) return 0;
      final mean = lines.reduce((a, b) => a + b) / lines.length;
      return (mean + 0.5) * 2 / GameConfig.boardSize - 1;
    }

    return IgnorePointer(
      child: Center(
        child: SizedBox.square(
          dimension: size,
          child: Align(
            alignment: Alignment(
              axis(_c.lastClearedCols),
              axis(_c.lastClearedRows),
            ),
            child: TweenAnimationBuilder<double>(
              key: ValueKey('points-${_c.placementSeq}'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 520),
              onEnd: () {
                if (_popup == _Popup.clear) {
                  setState(() => _popup = _Popup.points);
                }
              },
              builder: (context, t, child) => Opacity(
                opacity: ((1 - t) * 4).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, -8 * t),
                  child: child,
                ),
              ),
              child: SizedBox(
                width: min(96, size * 0.65),
                height: min(46, size * 0.45),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _moveFeedback(AppLocalizations.of(context)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _moveFeedback(AppLocalizations l10n) {
    final preview = _preview;
    final scheme = Theme.of(context).colorScheme;
    final slot = _dragSlot;
    if (_popup == _Popup.noSpace || (slot != null && !_playable[slot])) {
      return Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.block_rounded,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
                Text(
                  l10n.pieceDoesNotFit,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (preview != null &&
        (!widget.settings.previewLinesEnabled ||
            !preview.valid ||
            preview.linesToClear == 0)) {
      return null;
    }
    if (preview == null && (_popup == null || _c.lastGained <= 0)) {
      return null;
    }
    final estimate = preview == null ? null : _c.scoreFor(preview);
    final multiplier = estimate?.multiplier ?? _c.lastMultiplier;
    final combo = multiplier >= 2;
    final cleared = estimate != null || _c.lastLines > 0;
    final accent = combo ? const Color(0xFFFFD570) : const Color(0xFF8ADEC5);
    final foreground = estimate != null || !cleared
        ? scheme.onSurface
        : const Color(0xFF10212E);
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: estimate != null
            ? scheme.surface
            : cleared
            ? accent
            : scheme.surfaceContainerHighest,
        border: estimate == null ? null : Border.all(color: accent, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: DefaultTextStyle(
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 16,
          height: 1.1,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cleared) ...[
                  Icon(
                    estimate != null
                        ? Icons.visibility_outlined
                        : combo
                        ? Icons.bolt_rounded
                        : Icons.view_headline_rounded,
                    color: foreground,
                    size: 18,
                    semanticLabel: estimate != null
                        ? l10n.settingsPreviewLines
                        : l10n.summaryLines(_c.lastLines),
                  ),
                  const SizedBox(width: 3),
                ],
                Text('+${estimate?.gained ?? _c.lastGained}'),
              ],
            ),
            if (combo)
              Text(
                l10n.comboLabel(multiplier),
                style: const TextStyle(fontSize: 13),
              ),
          ],
        ),
      ),
    );
    if (estimate != null || !_animationsEnabled) return badge;
    return TweenAnimationBuilder<double>(
      key: ValueKey(_c.placementSeq),
      tween: Tween(begin: 0.8, end: 1),
      duration: const Duration(milliseconds: 170),
      curve: Curves.easeOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: badge,
    );
  }

  Widget _actionLabel(String label) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 24),
    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
  );

  Widget _scoreColumn(
    String label,
    int value,
    Color color, {
    required String semanticLabel,
    bool record = false,
  }) {
    return Expanded(
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: semanticLabel,
        child: Column(
          children: [
            // Scaling a longer label or score must not resize the playfield.
            SizedBox(
              height: 20,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (record) ...[
                      _recordIcon(14, color),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        color: record
                            ? color
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: FittedBox(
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
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onMenu == null) return _content();
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _returnToMenu();
      },
      child: _content(),
    );
  }

  Widget _recordIcon(double size, Color color) {
    final trophy = Icon(Icons.emoji_events_rounded, size: size, color: color);
    if (!_animationsEnabled || _recordAtEntry) return trophy;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('record-pulse'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 540),
      builder: (context, t, child) => Transform.scale(
        scale: 1 + 0.38 * sin(pi * t),
        child: Transform.rotate(angle: 0.2 * sin(2 * pi * t), child: child),
      ),
      child: trophy,
    );
  }

  Widget _musicButton(AppLocalizations l10n) {
    final settings = widget.settings;
    final audible = settings.musicEnabled && settings.musicVolume > 0;
    return IconButton(
      key: const ValueKey('game-music'),
      tooltip: audible ? l10n.disableMusic : l10n.enableMusic,
      icon: Icon(audible ? Icons.music_note_rounded : Icons.music_off_rounded),
      color: audible ? Theme.of(context).colorScheme.primary : null,
      onPressed: () => settings.toggleMusic(),
    );
  }

  Widget _narrowScores(AppLocalizations l10n, ColorScheme scheme) {
    Widget value(IconData icon, int number, Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon == Icons.emoji_events_rounded)
          _recordIcon(16, color)
        else
          Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          '$number',
          semanticsLabel: label,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  value(
                    Icons.star_rounded,
                    _c.score,
                    scheme.onSurface,
                    l10n.scoreValue(_c.score),
                  ),
                  value(
                    _c.isNewRecord
                        ? Icons.emoji_events_rounded
                        : Icons.emoji_events_outlined,
                    _c.best,
                    AppVisuals.bestScoreColor(context),
                    _c.isNewRecord
                        ? '${l10n.newRecord} ${_c.best}'
                        : l10n.bestValue(_c.best),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _pointsOnBoard ? null : _moveFeedback(l10n),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, BoxConstraints bounds) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final compact = bounds.maxHeight < 390 || bounds.maxWidth < 280;
    final scores = compact && bounds.maxWidth < 300
        ? _narrowScores(l10n, scheme)
        : Row(
            children: [
              _scoreColumn(
                l10n.score,
                _c.score,
                scheme.onSurface,
                semanticLabel: l10n.scoreValue(_c.score),
              ),
              // Reserve space so feedback never covers the board or moves the buttons.
              SizedBox(
                width: compact ? 76 : 96,
                height: 46,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _pointsOnBoard ? null : _moveFeedback(l10n),
                ),
              ),
              _scoreColumn(
                l10n.best,
                _c.best,
                AppVisuals.bestScoreColor(context),
                record: _c.isNewRecord,
                semanticLabel: _c.isNewRecord
                    ? '${l10n.newRecord} ${_c.best}'
                    : l10n.bestValue(_c.best),
              ),
            ],
          );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          children: [
            if (widget.onMenu != null)
              IconButton.filledTonal(
                onPressed: _returnToMenu,
                tooltip: l10n.backToMenu,
                icon: const Icon(Icons.home_outlined),
              ),
            Expanded(child: scores),
            if (bounds.maxWidth >= 280) _musicButton(l10n),
            IconButton.outlined(
              onPressed: _confirmRestart,
              tooltip: l10n.restart,
              icon: const Icon(Icons.replay_rounded),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.sizeOf(context).height < 540 ? 4 : 10,
        16,
        4,
      ),
      child: Column(
        children: [
          scores,
          const SizedBox(height: 4),
          Row(
            children: [
              if (widget.onMenu != null) ...[
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _returnToMenu,
                    icon: const Icon(Icons.home_outlined, size: 18),
                    label: _actionLabel(l10n.backToMenu),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              _musicButton(l10n),
              const SizedBox(width: 4),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _confirmRestart,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: _actionLabel(l10n.restart),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _playArea(
    BuildContext context,
    BoxConstraints constraints,
    TrayPiece? dragged,
  ) {
    final moved = _c.placementSeq != _entryPlacement;
    _trayHeight = (constraints.maxHeight - constraints.maxWidth + 8).clamp(
      constraints.maxHeight < 296 ? 80.0 : 96.0,
      132.0,
    );
    // The centered board leaves (height - size) / 2
    // below it to the tray center. Reserve the minimum
    // lift, cancellation margin and half a cell there.
    final maxBoard =
        (constraints.maxHeight - 2 * (_minLift + _cancelMargin)) *
        GameConfig.boardSize /
        (GameConfig.boardSize + 1);
    final size = max(
      0.0,
      min(
        min(maxBoard, constraints.maxWidth - 16),
        constraints.maxHeight - _trayHeight - 8,
      ),
    );
    _cellSize = size / GameConfig.boardSize;
    _ghostLift = GameScreen.dragLift(
      (constraints.maxHeight - size) / 2,
      _cellSize,
    );
    final slotWidth = constraints.maxWidth / 3;
    final gap = (constraints.maxHeight - _trayHeight - size) / 2;
    final showHint =
        gap >= 36 &&
        _c.best == 0 &&
        _c.piecesPlaced == 0 &&
        dragged == null &&
        _returnPiece == null &&
        _c.board.every((cell) => cell == -1);
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: RepaintBoundary(
                  child: BoardView(
                    key: _boardKey,
                    board: _c.board,
                    size: size,
                    preview: _preview,
                    previewColor: dragged == null
                        ? null
                        : BoardPalette.of(context).piece(dragged.colorIndex),
                    placedCells: moved ? _c.lastPlacedCells : const {},
                    clearedRows: moved ? _c.lastClearedRows : const {},
                    clearedCols: moved ? _c.lastClearedCols : const {},
                    placementSeq: _c.placementSeq,
                    animationsEnabled: _animationsEnabled,
                    previewLinesEnabled: widget.settings.previewLinesEnabled,
                  ),
                ),
              ),
              if (_pointsOnBoard) _clearPoints(size),
              if (showHint)
                Positioned(
                  bottom: 0,
                  left: 16,
                  right: 16,
                  height: gap,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_upward_rounded,
                            size: 19,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.of(context).firstMoveHint,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: _trayHeight,
          child: Row(
            children: [
              for (var slot = 0; slot < 3; slot++)
                Expanded(child: Center(child: _traySlot(slot, slotWidth))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content() {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, widget.settings]),
      builder: (context, _) {
        if (_c.gameOver) {
          return RunSummaryScreen(
            game: _c,
            animationsEnabled: _animationsEnabled,
            onPlayAgain: () {
              if (_c.gameOver) _startNewGame();
            },
            onMenu: widget.onMenu == null ? null : _returnToMenu,
          );
        }
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(child: LayoutBuilder(builder: _gameWindow)),
        );
      },
    );
  }

  Widget _gameWindow(BuildContext context, BoxConstraints bounds) {
    // Allow 64 for the compact header, 88 for the tray and gap, and
    // at least 10 per cell. Insets and a save warning can shrink this area.
    final fits = bounds.maxHeight >= 232 && bounds.maxWidth >= 220;
    if (_windowFits != fits) {
      _windowFits = fits;
      if (!fits) _clearGesture();
      _syncTimer(WidgetsBinding.instance.lifecycleState);
    }
    if (!fits) {
      final l10n = AppLocalizations.of(context);
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.expandWindow, textAlign: TextAlign.center),
              if (widget.onMenu != null) ...[
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed: _returnToMenu,
                  child: Text(l10n.backToMenu),
                ),
              ],
            ],
          ),
        ),
      );
    }
    final preview = _preview;
    if (preview != null &&
        _previewIncludesLines != widget.settings.previewLinesEnabled) {
      _updatePreview(_dragSlot!, preview.anchorRow, preview.anchorCol);
    }
    final dragged = _dragSlot == null ? null : _c.tray[_dragSlot!];
    return Stack(
      key: _stackKey,
      children: [
        Column(
          children: [
            _header(context, bounds),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _playArea(context, constraints, dragged),
              ),
            ),
          ],
        ),
        if (dragged != null)
          ValueListenableBuilder<Offset>(
            valueListenable: _ghostTopLeft,
            builder: (_, offset, child) =>
                Positioned(left: offset.dx, top: offset.dy, child: child!),
            child: IgnorePointer(
              child: PieceCells(
                def: dragged.def,
                cellSize: _cellSize,
                colorIndex: dragged.colorIndex,
                opacity: _dragOpacity,
              ),
            ),
          ),
        if (_animationsEnabled &&
            _returnPiece != null &&
            _returnFrom != null &&
            _returnTo != null)
          _returnAnimation(_returnPiece!, _returnFrom!, _returnTo!),
      ],
    );
  }

  Widget _returnAnimation(TrayPiece piece, Offset from, Offset to) {
    return AnimatedBuilder(
      animation: _returnCtrl,
      builder: (context, _) {
        final t = _easeOut(_returnCtrl.value);
        final position = Offset.lerp(from, to, t)!;
        return Positioned(
          left: position.dx,
          top: position.dy,
          child: IgnorePointer(
            child: PieceCells(
              def: piece.def,
              cellSize: _cellSize + (_returnTrayCell - _cellSize) * t,
              colorIndex: piece.colorIndex,
              opacity: 0.9,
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
    final playable = _playable[slot];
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
    if (_animationsEnabled && _c.traySeq != _resumedTray) {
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
          final state = WidgetsBinding.instance.lifecycleState;
          // A new deal can precede its first frame. Only grab the piece
          // that this hit target actually displayed.
          if (event.buttons != kPrimaryButton ||
              !identical(piece, _c.tray[slot]) ||
              !_routeActive ||
              _confirmingRestart ||
              (state != null && state != AppLifecycleState.resumed)) {
            return;
          }
          _contact ??= (pointer: event.pointer, start: event.position);
        },
        onPointerMove: (event) => _onDragUpdate(slot, event),
        onPointerUp: (event) {
          if (_contact?.pointer != event.pointer) return;
          if (_dragSlot == null && !_playable[slot]) _showPopup(_Popup.noSpace);
          _endDrag(place: true);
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
