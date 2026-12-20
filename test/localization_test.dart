import 'dart:math';

import 'package:block_grid_app/game/game_config.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/main.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:block_grid_app/ui/menu_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_locale_helper.dart';

void main() {
  testWidgets('Russian locale shows Russian menu, game and game over', (
    tester,
  ) async {
    final c = GameController(rng: Random(1))..best = 15;
    await tester.pumpWidget(
      localizedApp(
        home: AppRoot(controller: c, settings: AppSettingsController()),
        locale: const Locale('ru'),
      ),
    );
    await tester.pump();
    expect(find.text('Сетка блоков'), findsOneWidget);
    expect(find.text('Играть'), findsOneWidget);
    expect(find.text('Рекорд: 15'), findsOneWidget);
    expect(find.text('Поддержать автора'), findsOneWidget);

    await tester.tap(find.text('Играть'));
    await tester.pump();
    expect(find.text('Счёт'), findsOneWidget);
    expect(find.text('Рекорд'), findsOneWidget);
    expect(find.text('Заново'), findsOneWidget);

    c.gameOver = true;
    c.notifyListeners();
    await tester.pump();
    expect(find.text('Игра окончена'), findsOneWidget);
    expect(find.text('Играть снова'), findsOneWidget);
    expect(find.text('В меню'), findsOneWidget);
  });

  testWidgets('English locale shows English labels', (tester) async {
    final c = GameController(rng: Random(1))..best = 21;
    await tester.pumpWidget(
      localizedApp(
        home: AppRoot(controller: c, settings: AppSettingsController()),
        locale: const Locale('en'),
      ),
    );
    await tester.pump();
    expect(find.text('Block Grid'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Best: 21'), findsOneWidget);
    expect(find.text('Support the author'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(find.text('Score'), findsOneWidget);
    expect(find.text('Best'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);

    c.gameOver = true;
    c.notifyListeners();
    await tester.pump();
    expect(find.text('Game over'), findsOneWidget);
    expect(find.text('Play again'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
  });

  testWidgets('Unsupported locale falls back to English', (tester) async {
    final c = GameController(rng: Random(1))..best = 5;
    await tester.pumpWidget(
      localizedApp(
        home: AppRoot(controller: c, settings: AppSettingsController()),
        locale: const Locale('ja'),
      ),
    );
    await tester.pump();
    expect(find.text('Block Grid'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Best: 5'), findsOneWidget);
    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(find.text('Score'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);
  });

  testWidgets('Support button calls Ko-fi URL and reports failure in Russian', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpWidget(
      localizedApp(
        home: MenuScreen(
          best: 0,
          onPlay: () {},
          onSettings: () {},
          openUrl: (uri) async {
            opened.add(uri);
            return false;
          },
        ),
        locale: const Locale('ru'),
      ),
    );
    expect(find.text('Поддержать автора'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tester.tap(find.text('Поддержать автора'));
    await tester.pump();
    expect(opened, [Uri.parse(supportUrl)]);
    expect(supportUrl, 'https://ko-fi.com/asqwed872_afk');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Не удалось открыть страницу поддержки'), findsOneWidget);
  });

  testWidgets('Support button opens URL successfully without SnackBar', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpWidget(
      localizedApp(
        home: MenuScreen(
          best: 0,
          onPlay: () {},
          onSettings: () {},
          openUrl: (uri) async {
            opened.add(uri);
            return true;
          },
        ),
        locale: const Locale('en'),
      ),
    );
    expect(find.text('Support the author'), findsOneWidget);
    await tester.tap(find.text('Support the author'));
    await tester.pump();
    expect(opened, [Uri.parse('https://ko-fi.com/asqwed872_afk')]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Long German, Spanish and French labels fit a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final code in ['de', 'es', 'pt', 'fr']) {
      final c = GameController(rng: Random(1))
        ..best = 123456
        ..score = 654321;
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(
            key: ValueKey(code),
            controller: c,
            settings: AppSettingsController(),
          ),
          locale: Locale(code),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'menu $code');
      // Walk into the game screen and show the game over card.
      final playButton = find.byType(FilledButton);
      await tester.tap(playButton);
      await tester.pump();
      c.gameOver = true;
      c.notifyListeners();
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'game over $code');
    }
  });

  testWidgets('Game screen score and game over render in German', (
    tester,
  ) async {
    final c = GameController(rng: Random(1))
      ..best = 300
      ..score = 120;
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: c, settings: AppSettingsController()),
        locale: const Locale('de'),
      ),
    );
    expect(find.text('Punkte'), findsOneWidget);
    expect(find.text('Rekord'), findsOneWidget);
    expect(find.text('Neustart'), findsOneWidget);
    c.gameOver = true;
    c.notifyListeners();
    await tester.pump();
    expect(find.text('Spiel beendet'), findsOneWidget);
    expect(find.text('Punkte: 120'), findsOneWidget);
    expect(find.text('Rekord: 300'), findsOneWidget);
    expect(find.text('Erneut spielen'), findsOneWidget);
  });
}
