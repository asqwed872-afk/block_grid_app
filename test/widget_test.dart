import 'dart:math';

import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_locale_helper.dart';

void main() {
  testWidgets('shows score, best, restart and board', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(
          controller: GameController(rng: Random(1)),
          settings: AppSettingsController(),
        ),
      ),
    );
    expect(find.text('Счёт'), findsOneWidget);
    expect(find.text('Рекорд'), findsOneWidget);
    expect(find.text('Заново'), findsOneWidget);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('short invalid drag returns piece without errors', (
    tester,
  ) async {
    final c = GameController(rng: Random(1));
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: c, settings: AppSettingsController()),
      ),
    );
    await tester.pumpAndSettle();
    final trayPieces = find.byType(PieceCells);
    expect(trayPieces, findsWidgets);
    // Start the pan on a filled cell of the first tray piece.
    final filledCell = find
        .descendant(
          of: trayPieces.first,
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color != Colors.transparent,
          ),
        )
        .first;
    // Tiny pan: not a valid placement (ghost stays near tray), so the
    // piece must animate back and remain in the tray.
    await tester.dragFrom(tester.getCenter(filledCell), const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.tray.whereType<Object>().length, 3);
  });
}
