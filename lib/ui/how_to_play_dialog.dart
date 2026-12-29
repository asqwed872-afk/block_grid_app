import 'package:flutter/material.dart';

import '../game/game_controller.dart';
import '../game/scoring.dart';
import '../l10n/app_localizations.dart';
import 'board_view.dart';

class HowToPlayDialog extends StatelessWidget {
  const HowToPlayDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(l10n.howToPlay),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.helpDrag, style: style),
          const SizedBox(height: 12),
          Text(l10n.helpLines, style: style),
          const SizedBox(height: 16),
          const Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: _ClearExample()),
          ),
          const SizedBox(height: 16),
          Text(l10n.helpCombo, style: style),
          const SizedBox(height: 12),
          Text(l10n.helpEnd, style: style),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}

// Filling the intersection clears both lines, leaving the other pieces in place.
class _ClearExample extends StatelessWidget {
  const _ClearExample();

  @override
  Widget build(BuildContext context) {
    final after = List.filled(64, -1)
      ..[9] = 1
      ..[10] = 1
      ..[17] = 1
      ..[45] = 0
      ..[46] = 0
      ..[54] = 0;
    final before = List.of(after);
    for (var i = 0; i < 8; i++) {
      if (i == 3) continue;
      before[3 * 8 + i] = 2;
      before[i * 8 + 3] = 2;
    }
    const preview = PlacementPreview(
      valid: true,
      anchorRow: 3,
      anchorCol: 3,
      cells: {(3, 3)},
      rowsToClear: {3},
      colsToClear: {3},
    );
    final points = Scoring.score(
      cells: 1,
      lines: preview.linesToClear,
      streakBefore: 0,
    ).gained;
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BoardView(
          board: before,
          size: 104,
          preview: preview,
          animationsEnabled: false,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '+$points',
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
              Icon(Icons.arrow_forward_rounded, color: color),
            ],
          ),
        ),
        BoardView(
          board: after,
          size: 104,
          preview: null,
          animationsEnabled: false,
        ),
      ],
    );
  }
}
