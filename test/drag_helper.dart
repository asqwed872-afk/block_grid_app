import 'package:block_grid_app/game/game_config.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finger offset for a target cell at the current test viewport size.
double dragLift(WidgetTester tester) {
  final board = tester.getRect(find.byType(BoardView));
  final center = tester.getCenter(find.byType(PieceCells).first);
  return GameScreen.dragLift(
    center.dy - board.bottom,
    board.width / GameConfig.boardSize,
  );
}
