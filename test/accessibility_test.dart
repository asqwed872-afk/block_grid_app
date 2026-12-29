import 'dart:math';

import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/game/settings_store.dart';
import 'package:block_grid_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in const [Size(360, 744), Size(360, 320)]) {
    testWidgets('Android tap sizes and labels across the game on $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(1));
      final settings = AppSettingsController(
        initial: const AppSettings(localeCode: 'ru', hapticsEnabled: false),
      );
      await tester.pumpWidget(
        BlockGridApp(controller: game, settings: settings),
      );
      Future<void> check(String screen) async {
        await tester.pumpAndSettle();
        await expectLater(
          tester,
          meetsGuideline(labeledTapTargetGuideline),
          reason: screen,
        );
        await expectLater(
          tester,
          meetsGuideline(androidTapTargetGuideline),
          reason: screen,
        );
      }

      Future<void> open(String title) async {
        final button = find.text(title);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await check(title);
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      await check('Welcome');
      await open('Как играть');
      await back();
      await open('Настройки');
      await open('Язык');
      await back();
      final list = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Свои звуки'),
        150,
        scrollable: list,
      );
      await open('Свои звуки');
      await tester.scrollUntilVisible(
        find.text('Выбрать фон'),
        150,
        scrollable: list,
      );
      await check('Appearance');
      await back();
      await open('Играть');
      await tester.tap(find.byIcon(Icons.replay_rounded));
      await check('Restart');
      await back();
      await back();
      await check('Resume menu');
      await open('Новая игра');
      await back();
      await open('Продолжить');
      game.gameOver = true;
      game.notifyListeners();
      await check('Run summary');
      await open('Посмотреть поле');
      await back();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
