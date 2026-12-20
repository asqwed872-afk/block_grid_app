import 'dart:math';

import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_locale_helper.dart';

Future<GameController> pumped(WidgetTester tester, {int best = 0}) async {
  final c = GameController(rng: Random(1))..best = best;
  await tester.pumpWidget(
    localizedApp(
      home: AppRoot(controller: c, settings: AppSettingsController()),
    ),
  );
  await tester.pump();
  return c;
}

void main() {
  testWidgets('menu shows title and Play, hides best when 0', (tester) async {
    await pumped(tester);
    expect(find.text('Сетка блоков'), findsOneWidget);
    expect(find.text('Играть'), findsOneWidget);
    expect(find.textContaining('Рекорд'), findsNothing);
  });

  testWidgets('menu shows best when > 0 and Play opens the game', (
    tester,
  ) async {
    final c = await pumped(tester, best: 42);
    expect(find.text('Рекорд: 42'), findsOneWidget);
    c.score = 99; // stale run state must reset on Play
    await tester.tap(find.text('Играть'));
    await tester.pump();
    expect(find.text('Счёт'), findsOneWidget);
    expect(find.text('Заново'), findsOneWidget);
    expect(c.score, 0);
  });

  testWidgets('game over offers В меню back to menu', (tester) async {
    final c = await pumped(tester, best: 7);
    await tester.tap(find.text('Играть'));
    await tester.pump();
    c.gameOver = true;
    c.notifyListeners();
    await tester.pump();
    expect(find.text('Игра окончена'), findsOneWidget);
    expect(find.text('Играть снова'), findsOneWidget);
    await tester.tap(find.text('В меню'));
    await tester.pump();
    expect(find.text('Играть'), findsOneWidget);
    expect(c.best, 7);
  });
}
