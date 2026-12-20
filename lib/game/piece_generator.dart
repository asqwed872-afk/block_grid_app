import 'dart:math';

import 'game_config.dart';
import 'models.dart';
import 'piece_catalog.dart';

/// Board-blind tray dealer (spec §4). Receives only RNG, probabilities,
/// dealt-hand index and guardrail rules — never the board.
class PieceGenerator {
  final Random _rng;
  PieceGenerator(this._rng);

  PieceClass _drawClass(ClassProbabilities probs) {
    final roll = _rng.nextDouble();
    if (roll < probs.easy) return PieceClass.easy;
    if (roll < probs.easy + probs.medium) return PieceClass.medium;
    return PieceClass.hard;
  }

  PieceDef _drawShape(PieceClass cls) {
    final list = PieceCatalog.byClass(cls);
    return list[_rng.nextInt(list.length)];
  }

  List<PieceDef> dealTray({
    required ClassProbabilities probs,
    required int dealtHandIndex,
  }) {
    var effective = probs;
    if (dealtHandIndex < GameConfig.openingNoHardTrays) {
      // Opening ramp: no Hard, Easy/Medium renormalized proportionally.
      final sum = probs.easy + probs.medium;
      effective = ClassProbabilities(
        easy: sum == 0 ? 0.5 : probs.easy / sum,
        medium: sum == 0 ? 0.5 : probs.medium / sum,
        hard: 0,
      );
    }

    final tray = [
      _drawShape(_drawClass(effective)),
      _drawShape(_drawClass(effective)),
      _drawShape(_drawClass(effective)),
    ];

    // Guardrail: do not deal three identical Hard shapes.
    if (tray.every((p) => p.cls == PieceClass.hard) &&
        tray[0].id == tray[1].id &&
        tray[1].id == tray[2].id) {
      for (
        var attempt = 0;
        attempt < 10 && tray[2].id == tray[0].id;
        attempt++
      ) {
        tray[2] = _drawShape(PieceClass.hard);
      }
    }

    // Guardrail: at most two Hard per tray.
    if (tray.every((p) => p.cls == PieceClass.hard)) {
      tray[2] = _drawShape(PieceClass.medium);
    }

    return tray;
  }
}
