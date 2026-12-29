import 'dart:math';

import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/l10n/app_localizations.dart';
import 'package:block_grid_app/main.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/run_summary_screen.dart';
import 'package:flutter/material.dart';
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
  testWidgets(
    'a double tap cannot stack dialogs or deal twice on play and replay',
    (tester) async {
      final game = await pumped(tester);
      Future<void> doubleTap(Finder target) async {
        await tester.tap(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      await doubleTap(find.text('Настройки'));
      await doubleTap(find.text('Язык'));
      await back();
      expect(find.byType(SimpleDialog), findsNothing);
      await back();
      expect(find.text('Играть'), findsOneWidget);
      await doubleTap(find.text('Как играть'));
      await back();
      expect(find.byType(AlertDialog), findsNothing);
      final before = game.traySeq;
      await doubleTap(find.text('Играть'));
      expect(game.traySeq, before + 1);
      game.gameOver = true;
      game.notifyListeners();
      await tester.pumpAndSettle();
      await doubleTap(find.text('Играть снова'));
      expect(game.traySeq, before + 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('the summary counts combos from the second consecutive clear', (
    tester,
  ) async {
    final game = GameController(rng: Random(1))..gameOver = true;
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = await AppLocalizations.delegate.load(locale);
      for (final multiplier in [0, 1, 2, 5]) {
        game.maxCombo = multiplier;
        game.linesCleared = multiplier;
        await tester.pumpWidget(
          localizedApp(
            locale: locale,
            home: RunSummaryScreen(
              game: game,
              animationsEnabled: false,
              onPlayAgain: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        final combo = multiplier >= 2;
        expect(
          find.text(l10n.summaryNoCombo),
          combo ? findsNothing : findsOneWidget,
        );
        expect(
          find.text(l10n.summaryMaxCombo(multiplier)),
          combo ? findsOneWidget : findsNothing,
        );
        expect(find.text(l10n.summaryLines(multiplier)), findsOneWidget);
      }
    }
  });

  testWidgets('long wrapped statistics leave both summary actions on screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final game = GameController(rng: Random(1))
      ..gameOver = true
      ..best = 234567
      ..score = 123456
      ..linesCleared = 1234
      ..piecesPlaced = 3456;
    for (final locale in const [
      Locale('ru'),
      Locale('de'),
      Locale('es'),
      Locale('fr'),
      Locale('pt'),
      Locale('pt', 'BR'),
      Locale('en'),
    ]) {
      await tester.pumpWidget(
        localizedApp(
          locale: locale,
          home: RunSummaryScreen(
            game: game,
            animationsEnabled: false,
            onPlayAgain: () {},
            onMenu: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final replay = find.byIcon(Icons.replay_rounded);
      final home = find.byIcon(Icons.home_outlined);
      expect(replay.hitTestable(), findsOneWidget, reason: '$locale');
      expect(home.hitTestable(), findsOneWidget, reason: '$locale');
      final original = tester.getCenter(home);
      await tester.ensureVisible(find.byIcon(Icons.grid_on_rounded));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.grid_on_rounded).hitTestable(), findsOneWidget);
      expect(tester.getCenter(home), original);
    }
  });

  testWidgets(
    'help and settings stay clear of a saved board in a narrow menu',
    (tester) async {
      tester.view.physicalSize = const Size(240, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = GameController(rng: Random(4))..best = 112;
      await game.newGame();
      game.board[1] = 4;
      await tester.pumpWidget(
        localizedApp(
          home: AppRoot(controller: game, settings: AppSettingsController()),
        ),
      );
      await tester.pumpAndSettle();
      final help = find.widgetWithIcon(IconButton, Icons.help_outline_rounded);
      final board = find.byType(BoardView);
      expect(tester.getRect(help).overlaps(tester.getRect(board)), isFalse);
      expect(tester.getSize(help).width, greaterThanOrEqualTo(48));
      tester.view.physicalSize = const Size(360, 600);
      game.saveFailed = true;
      game.notifyListeners();
      await tester.pumpAndSettle();
      expect(tester.getSize(board).width, lessThan(140));
      expect(find.text('Настройки').hitTestable(), findsOneWidget);
      expect(find.text('Продолжить').hitTestable(), findsOneWidget);
      expect(find.text('Повторить').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('short screens keep settings and replay within reach', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = GameController(rng: Random(1))..best = 500;
    await game.newGame();
    game.board[0] = 2;
    game.score = 123;
    await tester.pumpWidget(
      localizedApp(
        home: AppRoot(controller: game, settings: AppSettingsController()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(BoardView)).width, lessThan(140));
    expect(find.text('Настройки').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();
    game.gameOver = true;
    game.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Играть снова').hitTestable(), findsOneWidget);
    expect(find.text('В меню').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Играть снова'));
    await tester.pumpAndSettle();
    expect(game.score, 0);
    expect(game.best, 500);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'opening the rules preserves a saved game and shows a double clear',
    (tester) async {
      final game = await pumped(tester);
      await game.newGame();
      game.score = 76;
      game.board[0] = 1;
      await tester.pump();
      await tester.tap(find.byTooltip('Как играть'));
      await tester.pumpAndSettle();
      final examples = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(BoardView),
      );
      expect(examples, findsNWidgets(2));
      expect(tester.widget<BoardView>(examples.first).preview?.linesToClear, 2);
      expect(find.text('+31'), findsOneWidget);
      expect(
        find.textContaining('отпустите палец в центре лотка'),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Счёт: 76'), findsOneWidget);
      expect(game.board[0], 1);
      expect(game.piecesPlaced, 0);
    },
  );

  testWidgets('rules scroll and close on narrow screens in every language', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final locale in const [
      Locale('ru'),
      Locale('en'),
      Locale('pt'),
      Locale('pt', 'BR'),
      Locale('fr'),
      Locale('es'),
      Locale('de'),
    ]) {
      await tester.pumpWidget(
        localizedApp(
          locale: locale,
          home: AppRoot(
            key: ValueKey(locale),
            controller: GameController(),
            settings: AppSettingsController(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = await AppLocalizations.delegate.load(locale);
      expect(find.text(l10n.play).hitTestable(), findsOneWidget);
      expect(find.text(l10n.settings).hitTestable(), findsOneWidget);
      await tester.tap(find.text(l10n.howToPlay));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$locale');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
  });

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
    expect(find.text('Как играть'), findsNothing);
    expect(find.byTooltip('Как играть'), findsOneWidget);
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
