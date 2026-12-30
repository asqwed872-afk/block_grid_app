import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:block_grid_app/audio/game_audio.dart';
import 'package:block_grid_app/game/best_score_store.dart';
import 'package:block_grid_app/game/game_config.dart';
import 'package:block_grid_app/game/game_controller.dart';
import 'package:block_grid_app/game/models.dart';
import 'package:block_grid_app/game/piece_catalog.dart';
import 'package:block_grid_app/game/settings_controller.dart';
import 'package:block_grid_app/game/settings_store.dart';
import 'package:block_grid_app/main.dart';
import 'package:block_grid_app/services/media_import_service.dart';
import 'package:block_grid_app/ui/app_background.dart';
import 'package:block_grid_app/ui/board_view.dart';
import 'package:block_grid_app/ui/game_screen.dart';
import 'package:block_grid_app/ui/menu_screen.dart';
import 'package:block_grid_app/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'drag_helper.dart';
import 'test_locale_helper.dart';

class _FullDiskFile extends Fake implements File {
  final bool alreadyExists;
  bool deleted = false;
  _FullDiskFile({required this.alreadyExists});

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) async {
    expect(exclusive, isTrue);
    if (alreadyExists) throw const FileSystemException('Name collision');
    return this;
  }

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async {
    throw const FileSystemException('Out of space');
  }

  @override
  Future<File> delete({bool recursive = false}) async {
    deleted = true;
    return this;
  }
}

class _DelayedImport extends MediaImportService {
  final selection = Completer<String?>();
  final deleted = <String>[];
  int picks = 0;

  @override
  Future<String?> pickAndImportBackground() {
    picks++;
    return selection.future;
  }

  @override
  Future<String?> pickAndImportSound(String actionKey) {
    picks++;
    return selection.future;
  }

  @override
  Future<void> deleteOwnedCopy(String path) async => deleted.add(path);
}

class FakeSettingsStore implements SettingsStore {
  AppSettings stored;
  Completer<void>? blockedRead;
  bool failSave = false;
  Completer<void>? blockedSave;
  int saves = 0;
  FakeSettingsStore([this.stored = const AppSettings()]);

  @override
  Future<AppSettings> load() async {
    final previous = stored;
    if (blockedRead != null) await blockedRead!.future;
    return previous;
  }

  @override
  Future<void> save(AppSettings settings) async {
    if (failSave) throw StateError('Save failed');
    final block = blockedSave;
    if (block != null) await block.future;
    stored = settings;
    saves++;
  }
}

class FakeBestStore implements BestScoreStore {
  int value;
  bool failClear = false;
  bool cleared = false;
  FakeBestStore(this.value);

  @override
  Future<int> load() async => value;

  @override
  Future<void> save(int v) async => value = v;

  @override
  Future<void> clear() async {
    if (failClear) throw StateError('Clear failed');
    value = 0;
    cleared = true;
  }
}

class FakeGameAudio implements GameAudio {
  int previewStops = 0;
  @override
  Future<void> stopPreview() async => previewStops++;

  final List<String> events = [];
  AppSettings? lastSettings;
  bool previewResult = true;
  Completer<void>? validating;
  bool paused = false;
  bool resumed = false;
  bool disposed = false;

  @override
  Future<void> applySettings(AppSettings settings) async {
    lastSettings = settings;
  }

  @override
  Future<void> playPlace() async => events.add('place');

  @override
  Future<void> playClear() async => events.add('clear');

  @override
  Future<void> playCombo(int multiplier) async =>
      events.add('combo:$multiplier');

  @override
  Future<void> playLose() async => events.add('lose');

  @override
  Future<void> playClick() async => events.add('click');

  @override
  Future<bool> previewAction(GameSoundAction action) async {
    events.add('preview:${action.name}');
    return previewResult;
  }

  @override
  Future<bool> previewFile(String path, {double? volume}) async {
    events.add(volume == 0 ? 'validateFile' : 'previewFile');
    if (validating != null) await validating!.future;
    return previewResult;
  }

  @override
  Future<void> pauseMusic() async {
    paused = true;
  }

  @override
  Future<void> resumeMusic() async {
    resumed = true;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

Future<void> _dragTrayPieceToAnchor(
  WidgetTester tester,
  GameController c, {
  required int row,
  required int col,
}) async {
  final boardBox = tester.renderObject<RenderBox>(find.byType(BoardView));
  final boardTopLeft = boardBox.localToGlobal(Offset.zero);
  final cell = boardBox.size.width / 8;
  final target =
      boardTopLeft +
      Offset(col * cell + cell / 2, row * cell + cell + dragLift(tester));
  final start = tester.getCenter(find.byType(PieceCells).first);
  final gesture = await tester.startGesture(start);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.moveTo(Offset(start.dx, start.dy - 20));
  await tester.pump(const Duration(milliseconds: 20));
  await gesture.moveTo(target);
  await tester.pump(const Duration(milliseconds: 20));
  await gesture.up();
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 1500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('settings store', () {
    test(
      'replaced media stays available until the new paths are saved',
      () async {
        const initial = AppSettings(
          customBackgroundPath: 'old.jpg',
          customPlaceSoundPath: 'place.wav',
          customClearSoundPath: 'place.wav',
        );
        final store = FakeSettingsStore(initial)..failSave = true;
        final deleted = <String>[];
        final settings = AppSettingsController(
          store: store,
          initial: initial,
          deleteUnusedCopy: (path) async => deleted.add(path),
        );
        await settings.setCustomBackgroundPath('new.jpg');
        await settings.clearCustomPlaceSoundPath();
        expect(store.stored, initial);
        expect(deleted, isEmpty);
        store.failSave = false;
        await settings.persist();
        expect(store.stored, settings.settings);
        expect(deleted, ['old.jpg']);
        await settings.clearCustomClearSoundPath();
        expect(deleted, ['old.jpg', 'place.wav']);
      },
    );

    test('reselecting a file before retry keeps the original copy', () async {
      const initial = AppSettings(customBackgroundPath: 'old.jpg');
      final store = FakeSettingsStore(initial)..failSave = true;
      final deleted = <String>[];
      final settings = AppSettingsController(
        store: store,
        initial: initial,
        deleteUnusedCopy: (path) async => deleted.add(path),
      );
      await settings.selectTheme('light');
      store.failSave = false;
      await settings.setCustomBackgroundPath('old.jpg');
      expect(deleted, isEmpty);
      expect(store.stored.customBackgroundPath, 'old.jpg');
    });

    test(
      'SharedPrefsSettingsStore loads defaults and persists values',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = SharedPrefsSettingsStore();
        final defaults = await store.load();
        expect(defaults.hapticsEnabled, isTrue);
        expect(defaults.animationsEnabled, isTrue);
        expect(defaults.previewLinesEnabled, isTrue);
        expect(defaults.localeCode, 'system');
        expect(defaults.sfxEnabled, isTrue);
        expect(defaults.musicEnabled, isFalse);
        expect(defaults.sfxVolume, AppSettings.defaultSfxVolume);
        expect(defaults.musicVolume, AppSettings.defaultMusicVolume);
        expect(defaults.themeCode, 'dark');
        expect(defaults.customBackgroundPath, isEmpty);
        expect(defaults.customPlaceSoundPath, isEmpty);
        expect(defaults.customClearSoundPath, isEmpty);
        expect(defaults.customLoseSoundPath, isEmpty);

        const configured = AppSettings(
          hapticsEnabled: false,
          animationsEnabled: false,
          previewLinesEnabled: false,
          localeCode: 'de',
          sfxEnabled: false,
          musicEnabled: true,
          sfxVolume: 0.25,
          musicVolume: 0.75,
          themeCode: 'gradient',
          customBackgroundPath: '/data/bg.jpg',
          customPlaceSoundPath: '/data/place.mp3',
          customClearSoundPath: '/data/clear.wav',
          customLoseSoundPath: '/data/lose.ogg',
        );
        await store.save(configured);
        final loaded = await store.load();
        expect(loaded, configured);

        SharedPreferences.setMockInitialValues({
          GameConfig.settingsLocaleKey: 'unknown',
          GameConfig.settingsThemeKey: 'neon',
          GameConfig.settingsSfxVolumeKey: 2.5,
          GameConfig.settingsMusicVolumeKey: -1.0,
        });
        final sanitized = await store.load();
        expect(sanitized.localeCode, 'system');
        expect(sanitized.themeCode, 'dark');
        expect(sanitized.sfxVolume, 1.0);
        expect(sanitized.musicVolume, 0.0);
      },
    );

    test('controller loads through fake store and persists changes', () async {
      final store = FakeSettingsStore(
        const AppSettings(
          hapticsEnabled: false,
          animationsEnabled: false,
          previewLinesEnabled: false,
          localeCode: 'es',
        ),
      );
      final controller = AppSettingsController(store: store);
      expect(controller.localeCode, 'system');
      expect(controller.locale, isNull);
      await controller.load();
      expect(controller.hapticsEnabled, isFalse);
      expect(controller.locale, const Locale('es'));

      await controller.setHapticsEnabled(true);
      await controller.setAnimationsEnabled(true);
      await controller.setPreviewLinesEnabled(true);
      await controller.setLocaleCode('pt_BR');
      expect(store.saves, 4);
      expect(store.stored.hapticsEnabled, isTrue);
      expect(store.stored.animationsEnabled, isTrue);
      expect(store.stored.previewLinesEnabled, isTrue);
      expect(store.stored.localeCode, 'pt_BR');
      expect(controller.locale, const Locale('pt', 'BR'));
    });

    test('controller persists sound, theme and custom paths', () async {
      final store = FakeSettingsStore();
      final controller = AppSettingsController(store: store);
      await controller.load();

      await controller.setSfxEnabled(false);
      await controller.setMusicEnabled(true);
      await controller.setSfxVolume(0.35);
      await controller.setMusicVolume(1.7);
      await controller.setCustomPlaceSoundPath('/data/p.mp3');
      await controller.setCustomClearSoundPath('/data/c.wav');
      await controller.setCustomLoseSoundPath('/data/l.ogg');
      await controller.setCustomBackgroundPath('/data/bg.jpg');
      await controller.selectTheme('light');

      expect(controller.sfxEnabled, isFalse);
      expect(controller.musicEnabled, isTrue);
      expect(controller.sfxVolume, closeTo(0.35, 1e-9));
      expect(controller.musicVolume, 1.0);
      expect(controller.themeCode, 'light');
      expect(controller.customBackgroundPath, isEmpty);
      expect(controller.customPlaceSoundPath, '/data/p.mp3');
      expect(controller.customClearSoundPath, '/data/c.wav');
      expect(controller.customLoseSoundPath, '/data/l.ogg');
      expect(controller.localeCode, 'system');
      expect(store.stored, controller.settings);
      expect(store.stored.themeCode, 'light');
      expect(store.stored.customPlaceSoundPath, '/data/p.mp3');
    });

    test(
      'controller clears missing custom paths on load and persists',
      () async {
        final store = FakeSettingsStore(
          const AppSettings(
            sfxEnabled: false,
            musicEnabled: true,
            sfxVolume: 0.4,
            themeCode: 'light',
            customBackgroundPath: '/missing/bg.jpg',
            customPlaceSoundPath: '/missing/place.mp3',
            customClearSoundPath: '/missing/clear.wav',
            customLoseSoundPath: '/missing/lose.ogg',
          ),
        );
        final controller = AppSettingsController(store: store);
        await controller.load();
        expect(controller.customBackgroundPath, isEmpty);
        expect(controller.customPlaceSoundPath, isEmpty);
        expect(controller.customClearSoundPath, isEmpty);
        expect(controller.customLoseSoundPath, isEmpty);
        expect(controller.sfxEnabled, isFalse);
        expect(controller.musicEnabled, isTrue);
        expect(controller.sfxVolume, closeTo(0.4, 1e-9));
        expect(controller.themeCode, 'light');
        expect(store.saves, 1);
        expect(store.stored.customBackgroundPath, isEmpty);
        expect(store.stored.customPlaceSoundPath, isEmpty);
      },
    );

    test('controller keeps custom paths that exist on disk', () async {
      final dir = await Directory.systemTemp.createTemp('block_grid_paths_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      final file = File('${dir.path}${Platform.pathSeparator}bg.png');
      await file.writeAsBytes([1, 2, 3]);
      final store = FakeSettingsStore(
        AppSettings(
          customBackgroundPath: file.path,
          customPlaceSoundPath: file.path,
        ),
      );
      final controller = AppSettingsController(store: store);
      await controller.load();
      expect(controller.customBackgroundPath, file.path);
      expect(controller.customPlaceSoundPath, file.path);
      expect(store.saves, 0);
    });

    test('clearing best score keeps saved settings keys', () async {
      SharedPreferences.setMockInitialValues({});
      const configured = AppSettings(
        hapticsEnabled: false,
        animationsEnabled: false,
        previewLinesEnabled: false,
        localeCode: 'fr',
        sfxEnabled: false,
        musicEnabled: true,
        sfxVolume: 0.4,
        musicVolume: 0.6,
        themeCode: 'light',
        customBackgroundPath: '/data/bg.jpg',
        customPlaceSoundPath: '/data/place.mp3',
        customClearSoundPath: '/data/clear.wav',
        customLoseSoundPath: '/data/lose.ogg',
      );
      final settingsStore = SharedPrefsSettingsStore();
      await settingsStore.save(configured);
      final bestStore = SharedPrefsBestScoreStore();
      await bestStore.save(123);
      await bestStore.clear();
      expect(await bestStore.load(), 0);
      final loaded = await settingsStore.load();
      expect(loaded, configured);
    });

    test('a failed media write discards only the new partial copy', () async {
      for (final exists in [true, false]) {
        final file = _FullDiskFile(alreadyExists: exists);
        await expectLater(
          MediaImportService.writeNewCopy(file, Uint8List(20)),
          throwsA(
            isA<MediaImportException>().having(
              (e) => e.error,
              'reason',
              MediaImportError.writeFailed,
            ),
          ),
        );
        expect(file.deleted, !exists);
      }
    });

    test('cleanup only accepts filenames created by the importer in its own folders', () {
      final docs = Directory('game-documents');
      bool owned(String suffix) => MediaImportService.isImportedCopy(
        File.fromUri(docs.absolute.uri.resolve(suffix)),
        docs,
      );
      expect(owned('custom_sounds/place_123.wav'), isTrue);
      expect(owned('custom_sounds/lose_123.m4a'), isTrue);
      expect(owned('backgrounds/background_123.jpg'), isTrue);
      expect(owned('custom_sounds/original.wav'), isFalse);
      expect(owned('backgrounds/holiday.jpg'), isFalse);
      expect(owned('backgrounds/place_123.wav'), isFalse);
      expect(owned('background_123.jpg'), isFalse);
      expect(owned('../other/backgrounds/background_123.jpg'), isFalse);
      expect(owned('other/backgrounds/background_123.jpg'), isFalse);
    });

    test(
      'background copies keep portrait orientation without camera metadata',
      () {
        for (final width in [64, 1920]) {
          final source = img.Image(width: width, height: width ~/ 2);
          source.exif.imageIfd
            ..orientation = 6
            ..model = 'Test camera';
          final original = img.encodeJpg(source);
          expect(img.decodeJpg(original)!.exif.imageIfd.model, 'Test camera');
          final result = img.decodeJpg(
            MediaImportService.prepareBackgroundBytes(original),
          )!;
          expect(
            result.height,
            min(width, MediaImportService.maxBackgroundDimension),
          );
          expect(result.width, result.height ~/ 2);
          expect(result.exif.isEmpty, isTrue);
        }
      },
    );

    test('scaled JPEGs preserve orientation and the original aspect ratio', () {
      for (final width in [3201, 6401, 12801]) {
        final source = img.Image(width: width, height: 33);
        source.exif.imageIfd.orientation = 6;
        final output = img.decodeJpg(
          MediaImportService.prepareBackgroundBytes(img.encodeJpg(source)),
        )!;
        expect(output.height, 1600);
        expect(output.width, (33 * 1600 / width).round());
        expect(output.exif.isEmpty, isTrue);
      }
    });

    test('an extreme panorama retains at least one pixel on each axis', () {
      final image = img.encodePng(img.Image(width: 5000, height: 1));
      final result = img.decodeJpg(
        MediaImportService.prepareBackgroundBytes(image),
      )!;
      expect(result.width, MediaImportService.maxBackgroundDimension);
      expect(result.height, 1);
    });

    test('background import recognizes the file contents and flattens transparency', () {
      final source = img.Image(width: 32, height: 16, numChannels: 4);
      img.fill(source, color: img.ColorRgba8(255, 0, 0, 0));
      for (final bytes in [img.encodePng(source), img.encodeWebP(source)]) {
        final picture = img.decodeJpg(
          MediaImportService.prepareBackgroundBytes(bytes),
        )!;
        final center = picture.getPixel(16, 8);
        expect(center.r, closeTo(0x17, 3));
        expect(center.g, closeTo(0x23, 3));
        expect(center.b, closeTo(0x2B, 3));
      }
      expect(
        () => MediaImportService.prepareBackgroundBytes(img.encodeBmp(source)),
        throwsA(isA<MediaImportException>()),
      );
    });

    test(
      'media import validates audio headers and background images',
      () async {
        expect(
          () => MediaImportService.prepareBackgroundBytes(
            Uint8List.fromList([1, 2, 3]),
          ),
          throwsA(isA<MediaImportException>()),
        );
        expect(
          MediaImportService.hasValidAudioHeader(
            Uint8List.fromList([0xFF, 0xFB, 0, 0]),
            'mp3',
          ),
          isTrue,
        );
        expect(
          MediaImportService.hasValidAudioHeader(
            Uint8List.fromList([1, 2, 3, 4]),
            'wav',
          ),
          isFalse,
        );
        expect(
          MediaImportService.hasValidAudioHeader(
            Uint8List.fromList([0, 0, 0, 0]),
            'ogg',
          ),
          isFalse,
        );

        final png = img.encodePng(img.Image(width: 32, height: 16));
        final jpg = MediaImportService.prepareBackgroundBytes(png);
        final decoded = img.decodeJpg(jpg);
        expect(decoded, isNotNull);
        expect(decoded!.width, 32);

        final wide = img.encodePng(img.Image(width: 1700, height: 20));
        final resized = img.decodeJpg(
          await MediaImportService.prepareBackground(wide),
        );
        expect(resized, isNotNull);
        expect(resized!.width, MediaImportService.maxBackgroundDimension);
        await expectLater(
          MediaImportService.prepareBackground(Uint8List(3)),
          throwsA(isA<MediaImportException>()),
        );
      },
    );

    test('appVersion stays synced with pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*([^+\s]+)',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      expect(match!.group(1), appVersion);
    });
  });

  testWidgets('settings screen opens from menu with localized sections', (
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
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Игровые ощущения'), findsOneWidget);
    expect(find.text('Язык'), findsOneWidget);
    expect(find.text('Системный'), findsOneWidget);
    expect(find.text('Вибрация'), findsOneWidget);
    expect(find.text('Анимации'), findsOneWidget);
    expect(find.text('Подсветка линий'), findsOneWidget);

    Future<void> scrollTo(String text) async {
      await tester.scrollUntilVisible(
        find.text(text),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
    }

    await scrollTo('Звук');
    expect(find.text('Звуковые эффекты'), findsOneWidget);
    await scrollTo('Музыка');
    expect(find.text('Музыка'), findsOneWidget);
    await scrollTo('Свои звуки');
    expect(find.text('Прослушать'), findsNothing);
    await tester.tap(find.text('Свои звуки'));
    await tester.pumpAndSettle();
    expect(find.text('Установка блока'), findsOneWidget);
    expect(find.text('Прослушать'), findsWidgets);
    expect(find.byIcon(Icons.restore), findsNothing);
    await scrollTo('Оформление');
    expect(find.text('Тёмная'), findsOneWidget);
    expect(find.text('Светлая'), findsOneWidget);
    expect(find.text('Градиент'), findsOneWidget);
    await scrollTo('Выбрать фон');
    expect(find.text('Выбрать фон'), findsOneWidget);
    expect(find.byIcon(Icons.hide_image_outlined), findsNothing);
    await scrollTo('Сбросить рекорд');
    expect(find.text('Данные'), findsOneWidget);
    await scrollTo('Версия $appVersion');
    expect(find.text('О приложении'), findsOneWidget);
    expect(find.text('Версия $appVersion'), findsOneWidget);
  });

  testWidgets('manual language override updates UI and System is default', (
    tester,
  ) async {
    final store = FakeSettingsStore();
    final settings = AppSettingsController(store: store);
    await settings.load();
    expect(settings.localeCode, 'system');
    final c = GameController(rng: Random(1));
    await tester.pumpWidget(BlockGridApp(controller: c, settings: settings));
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Русский'), findsNothing);
    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.byType(ListTile),
      ),
      findsNWidgets(AppSettings.supportedLocaleCodes.length),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(settings.localeCode, 'system');
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Русский'));
    await tester.pumpAndSettle();
    expect(settings.localeCode, 'ru');
    expect(store.stored.localeCode, 'ru');
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Язык'), findsOneWidget);

    await tester.tap(find.text('Язык'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Системный'));
    await tester.pumpAndSettle();
    expect(settings.localeCode, 'system');
    expect(store.stored.localeCode, 'system');
    expect(find.text('Settings'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Game feel'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Language'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('System'), findsOneWidget);
  });

  testWidgets('audio changes reach players without rebuilding the app theme', (
    tester,
  ) async {
    final audio = FakeGameAudio();
    final store = FakeSettingsStore();
    final settings = AppSettingsController(store: store);
    await tester.pumpWidget(
      BlockGridApp(
        controller: GameController(),
        settings: settings,
        audio: audio,
      ),
    );
    final app = find.byType(MaterialApp);
    final original = tester.widget(app);
    for (final volume in [0.2, 0.3, 0.3, 0.5, 0.0]) {
      await settings.setSfxVolume(volume);
      await tester.pump();
      expect(tester.widget(app), same(original));
      expect(audio.lastSettings?.sfxVolume, volume);
      expect(
        tester.widget<MenuScreen>(find.byType(MenuScreen)).sfxEnabled,
        volume > 0,
      );
    }
    expect(store.saves, 4);
    await settings.setLocaleCode('ru');
    await tester.pumpAndSettle();
    expect(tester.widget(app), isNot(same(original)));
    expect(find.text('Играть'), findsOneWidget);
  });

  test('a delayed read cannot undo a newer setting', () async {
    final store = FakeSettingsStore()..blockedRead = Completer<void>();
    final settings = AppSettingsController(store: store);
    final loading = settings.load();
    await Future<void>.delayed(Duration.zero);
    await settings.setLocaleCode('fr');
    store.blockedRead!.complete();
    await loading;
    expect(store.stored.localeCode, 'fr');
    expect(settings.localeCode, 'fr');
  });

  test('a slow slider save cannot overwrite a later setting', () async {
    final first = Completer<void>();
    final store = FakeSettingsStore()..blockedSave = first;
    final settings = AppSettingsController(store: store);
    final early = settings.setMusicVolume(0.1);
    await Future<void>.delayed(Duration.zero);
    store.blockedSave = null;
    final middle = settings.setMusicVolume(0.2);
    final last = settings.setMusicVolume(0.8);
    expect(settings.musicVolume, 0.8);
    await Future<void>.delayed(Duration.zero);
    first.complete();
    await Future.wait([early, middle, last]);
    expect(store.stored.musicVolume, 0.8);
    expect(store.saves, 2);
  });

  testWidgets('a late settings failure remains actionable from the menu', (
    tester,
  ) async {
    final store = FakeSettingsStore();
    final settings = AppSettingsController(
      store: store,
      initial: const AppSettings(localeCode: 'ru'),
    );
    final game = GameController();
    await game.newGame();
    game.score = 85;
    await tester.pumpWidget(BlockGridApp(controller: game, settings: settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    final pending = Completer<void>();
    store.blockedSave = pending;
    await tester.tap(find.text('Вибрация'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Продолжить'), findsOneWidget);
    pending.completeError(StateError('Out of space'));
    await tester.pumpAndSettle();
    expect(find.text('Не удалось сохранить настройки.'), findsOneWidget);
    store.blockedSave = null;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Повторить'), findsNothing);
    expect(store.stored.hapticsEnabled, isFalse);
    expect(game.score, 85);
    expect(game.canContinue, isTrue);
  });

  testWidgets('a failed settings save keeps changes and offers retry', (
    tester,
  ) async {
    final store = FakeSettingsStore()..failSave = true;
    final settings = AppSettingsController(store: store);
    await tester.pumpWidget(
      localizedApp(
        home: SettingsScreen(game: GameController(), settings: settings),
        locale: const Locale('ru'),
      ),
    );
    await tester.tap(find.text('Вибрация'));
    await tester.pumpAndSettle();
    expect(settings.hapticsEnabled, isFalse);
    expect(store.stored.hapticsEnabled, isTrue);
    expect(find.text('Не удалось сохранить настройки.'), findsOneWidget);
    store.failSave = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(store.stored.hapticsEnabled, isFalse);
    expect(find.text('Повторить'), findsNothing);
  });

  testWidgets(
    'a failed sound preview keeps the current file and permits a retry',
    (tester) async {
      const sound = 'place_123.wav';
      const initial = AppSettings(customPlaceSoundPath: sound);
      final store = FakeSettingsStore(initial);
      final deleted = <String>[];
      final settings = AppSettingsController(
        store: store,
        initial: initial,
        deleteUnusedCopy: (path) async => deleted.add(path),
      );
      final audio = FakeGameAudio()..previewResult = false;
      await tester.pumpWidget(
        localizedApp(
          home: SettingsScreen(
            game: GameController(),
            settings: settings,
            audio: audio,
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.text(sound),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final preview = find.text('Прослушать').first;
      await tester.ensureVisible(preview);
      await tester.pumpAndSettle();
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(
        find.text('Не удалось воспроизвести звук. Попробуйте ещё раз.'),
        findsOneWidget,
      );
      expect(settings.customPlaceSoundPath, sound);
      expect(store.stored.customPlaceSoundPath, sound);
      expect(deleted, isEmpty);
      audio.previewResult = true;
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(
        audio.events.where((event) => event == 'preview:place'),
        hasLength(2),
      );
      final reset = find.byIcon(Icons.restore);
      expect(reset, findsOneWidget);
      await tester.ensureVisible(reset);
      await tester.pumpAndSettle();
      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(deleted, [sound]);
      expect(settings.customPlaceSoundPath, isEmpty);
      expect(reset, findsNothing);
      expect(audio.previewStops, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(audio.previewStops, 2);
    },
  );

  testWidgets(
    'the theme sample reflects the remaining tray without changing a run',
    (tester) async {
      final game = GameController(rng: Random(1));
      final settings = AppSettingsController(
        initial: const AppSettings(localeCode: 'ru'),
      );
      await tester.pumpWidget(
        BlockGridApp(controller: game, settings: settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Настройки'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Выбрать фон'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final board = find.byType(BoardView);
      final pieces = find.byType(PieceCells);
      expect(tester.widget<BoardView>(board).board, contains(4));
      expect(game.canContinue, isFalse);
      expect(pieces, findsNWidgets(3));
      await game.newGame();
      expect(game.place(0, 0, 0), isTrue);
      await tester.pumpAndSettle();
      final saved = List.of(game.board);
      final score = game.score;
      for (final theme in ['light', 'gradient', 'dark']) {
        await settings.selectTheme(theme);
        await tester.pumpAndSettle();
        expect(tester.widget<BoardView>(board).board, saved);
        expect(tester.widget<BoardView>(board).animationsEnabled, isFalse);
        expect(pieces, findsNWidgets(2));
        expect(tester.widget<PieceCells>(pieces.first).def, game.tray[1]?.def);
        expect(game.score, score);
        expect(game.piecesPlaced, 1);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('a custom background is the only selected option until removed', (
    tester,
  ) async {
    final service = _DelayedImport();
    final settings = AppSettingsController(
      initial: const AppSettings(
        customBackgroundPath: 'background_24.jpg',
        themeCode: 'light',
      ),
    );
    await tester.pumpWidget(
      localizedApp(
        home: SettingsScreen(
          game: GameController(),
          settings: settings,
          media: service,
        ),
      ),
    );
    final choose = find.text('Выбрать фон');
    await tester.scrollUntilVisible(
      choose,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(choose);
    await tester.pump();
    service.selection.completeError(
      const MediaImportException(MediaImportError.writeFailed),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Проверьте свободное место'), findsOneWidget);
    expect(settings.customBackgroundPath, 'background_24.jpg');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final light = find.widgetWithText(ListTile, 'Светлая');
    await tester.scrollUntilVisible(
      light,
      -120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(light).selected, isFalse);
    expect(find.text('Свой фон'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    await tester.tap(find.text('Убрать свой фон'));
    await tester.pumpAndSettle();
    expect(settings.customBackgroundPath, isEmpty);
    expect(tester.widget<ListTile>(light).selected, isTrue);
    expect(find.byIcon(Icons.check_circle_outline), findsNothing);
  });

  testWidgets('late import after leaving settings discards only the new copy', (
    tester,
  ) async {
    final service = _DelayedImport();
    final settings = AppSettingsController(
      initial: const AppSettings(themeCode: 'light'),
    );
    await tester.pumpWidget(
      localizedApp(
        home: SettingsScreen(
          game: GameController(),
          settings: settings,
          media: service,
        ),
      ),
    );
    final choose = find.text('Выбрать фон');
    await tester.scrollUntilVisible(
      choose,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(choose);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(choose);
    expect(service.picks, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    service.selection.complete('background_123.jpg');
    await tester.pump();
    expect(service.deleted, ['background_123.jpg']);
    expect(settings.themeCode, 'light');
    expect(settings.customBackgroundPath, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final scenario in [
    'muted',
    'closed during selection',
    'closed during validation',
  ]) {
    testWidgets(
      'sound import keeps the file and stops playback when $scenario',
      (tester) async {
        final service = _DelayedImport();
        final audio = FakeGameAudio();
        final settings = AppSettingsController(
          initial: AppSettings(sfxEnabled: scenario != 'muted'),
        );
        await tester.pumpWidget(
          localizedApp(
            home: SettingsScreen(
              game: GameController(),
              settings: settings,
              media: service,
              audio: audio,
            ),
          ),
        );
        final section = find.text('Свои звуки');
        await tester.scrollUntilVisible(
          section,
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(section);
        await tester.pumpAndSettle();
        final choose = find.byIcon(Icons.folder_open).first;
        await tester.ensureVisible(choose);
        await tester.pumpAndSettle();
        await tester.tap(choose);
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        final duringValidation = scenario == 'closed during validation';
        if (duringValidation) {
          audio.validating = Completer<void>();
          service.selection.complete('place_42.wav');
          await tester.pump();
        }
        if (scenario != 'muted') {
          await tester.ensureVisible(section);
          await tester.pump();
          await tester.tap(section);
          await tester.pumpAndSettle();
          expect(find.text('Прослушать'), findsNothing);
        }
        if (duringValidation) {
          audio.validating!.complete();
        } else {
          service.selection.complete('place_42.wav');
        }
        await tester.pumpAndSettle();
        expect(audio.events, [
          duringValidation ? 'previewFile' : 'validateFile',
        ]);
        if (scenario != 'muted') expect(audio.previewStops, 2);
        expect(settings.customPlaceSoundPath, 'place_42.wav');
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(service.deleted, isEmpty);
      },
    );
  }

  testWidgets(
    'screen readers distinguish volume sliders and sound action buttons',
    (tester) async {
      await tester.pumpWidget(
        localizedApp(
          home: SettingsScreen(
            game: GameController(),
            settings: AppSettingsController(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Громкость эффектов'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final effects = tester.getSemantics(
        find.bySemanticsLabel('Громкость эффектов'),
      );
      final music = tester.getSemantics(
        find.bySemanticsLabel('Громкость музыки'),
      );
      expect(effects.getSemanticsData().value, '80%');
      expect(music.getSemanticsData().value, '30%');
      final section = find.text('Свои звуки');
      await tester.ensureVisible(section);
      await tester.pumpAndSettle();
      await tester.tap(section);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Прослушать').first);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Установка блока, Прослушать'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Установка блока, Выбрать файл'),
        findsOneWidget,
      );
    },
  );

  testWidgets('toggles update settings state and persist', (tester) async {
    final store = FakeSettingsStore();
    final settings = AppSettingsController(store: store);
    await settings.load();
    await tester.pumpWidget(
      localizedApp(
        home: SettingsScreen(
          game: GameController(rng: Random(1)),
          settings: settings,
        ),
        locale: const Locale('ru'),
      ),
    );
    await tester.pump();

    Future<void> tapLabel(String label) async {
      await tester.scrollUntilVisible(
        find.text(label),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(label));
      await tester.pump();
    }

    await tapLabel('Вибрация');
    await tapLabel('Анимации');
    await tapLabel('Подсветка линий');
    await tapLabel('Звуковые эффекты');
    await tapLabel('Музыка');
    expect(settings.hapticsEnabled, isFalse);
    expect(settings.animationsEnabled, isFalse);
    expect(settings.previewLinesEnabled, isFalse);
    expect(settings.sfxEnabled, isFalse);
    expect(settings.musicEnabled, isTrue);
    expect(store.stored.hapticsEnabled, isFalse);
    expect(store.stored.animationsEnabled, isFalse);
    expect(store.stored.previewLinesEnabled, isFalse);
    expect(store.stored.sfxEnabled, isFalse);
    expect(store.stored.musicEnabled, isTrue);
  });

  testWidgets('game screen wires animation and preview settings to BoardView', (
    tester,
  ) async {
    final settings = AppSettingsController(
      initial: const AppSettings(
        previewLinesEnabled: false,
        animationsEnabled: false,
      ),
    );
    final c = GameController(rng: Random(1));
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: c, settings: settings),
        locale: const Locale('ru'),
      ),
    );
    var board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.animationsEnabled, isFalse);
    expect(board.previewLinesEnabled, isFalse);

    await settings.setPreviewLinesEnabled(true);
    await settings.setAnimationsEnabled(true);
    await tester.pump();
    board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.animationsEnabled, isTrue);
    expect(board.previewLinesEnabled, isTrue);
  });

  testWidgets('vibration toggle controls HapticFeedback on placement', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    Future<void> placeFirstPiece(AppSettingsController settings) async {
      final c = GameController(rng: Random(1));
      final single = PieceCatalog.byId('E01');
      c.tray = <TrayPiece?>[
        TrayPiece(single, 0),
        TrayPiece(single, 1),
        TrayPiece(single, 2),
      ];
      await tester.pumpWidget(
        localizedApp(
          home: GameScreen(controller: c, settings: settings),
          locale: const Locale('ru'),
        ),
      );
      await tester.pumpAndSettle();
      await _dragTrayPieceToAnchor(tester, c, row: 3, col: 4);
      expect(c.tray[0], isNull);
    }

    await placeFirstPiece(AppSettingsController());
    expect(
      calls.map((c) => c.arguments),
      contains('HapticFeedbackType.selectionClick'),
    );

    calls.clear();
    await placeFirstPiece(
      AppSettingsController(initial: const AppSettings(hapticsEnabled: false)),
    );
    expect(calls, isEmpty);
  });

  testWidgets('fake audio receives place, clear, combo and game over events', (
    tester,
  ) async {
    final e01 = PieceCatalog.byId('E01');
    final h03 = PieceCatalog.byId('H03');
    final audio = FakeGameAudio();
    final settings = AppSettingsController();

    final c = GameController(rng: Random(1));
    c.tray = <TrayPiece?>[
      TrayPiece(e01, 0),
      TrayPiece(e01, 1),
      TrayPiece(e01, 2),
    ];
    for (var col = 1; col < 8; col++) {
      c.board[3 * 8 + col] = 1;
    }
    c.streak = 1;
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: c, settings: settings, audio: audio),
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    await _dragTrayPieceToAnchor(tester, c, row: 3, col: 0);
    expect(c.tray[0], isNull);
    expect(audio.events, containsAll(['place', 'clear', 'combo:2']));
    expect(audio.events, isNot(contains('lose')));

    final audioLose = FakeGameAudio();
    final cLose = GameController(rng: Random(1));
    cLose.tray = <TrayPiece?>[
      TrayPiece(e01, 0),
      TrayPiece(h03, 1),
      TrayPiece(h03, 2),
    ];
    for (var i = 0; i < 64; i++) {
      cLose.board[i] = 1;
    }
    for (var i = 0; i < 8; i++) {
      cLose.board[i * 8 + i] = -1;
    }
    cLose.gameOver = false;
    await tester.pumpWidget(
      localizedApp(
        home: KeyedSubtree(
          key: const ValueKey('lose'),
          child: GameScreen(
            controller: cLose,
            settings: settings,
            audio: audioLose,
          ),
        ),
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    await _dragTrayPieceToAnchor(tester, cLose, row: 0, col: 0);
    expect(cLose.tray[0], isNull);
    expect(cLose.gameOver, isTrue);
    expect(audioLose.events, containsAll(['place', 'lose']));
  });

  testWidgets('disabled sfx does not call fake audio service', (tester) async {
    final e01 = PieceCatalog.byId('E01');
    final audio = FakeGameAudio();
    final settings = AppSettingsController(
      initial: const AppSettings(sfxEnabled: false),
    );
    final c = GameController(rng: Random(1));
    c.tray = <TrayPiece?>[
      TrayPiece(e01, 0),
      TrayPiece(e01, 1),
      TrayPiece(e01, 2),
    ];
    for (var col = 1; col < 8; col++) {
      c.board[3 * 8 + col] = 1;
    }
    c.streak = 1;
    await tester.pumpWidget(
      localizedApp(
        home: GameScreen(controller: c, settings: settings, audio: audio),
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    await _dragTrayPieceToAnchor(tester, c, row: 3, col: 0);
    expect(c.tray[0], isNull);
    expect(audio.events, isEmpty);

    await tester.pumpWidget(
      localizedApp(
        home: MenuScreen(
          best: 0,
          onPlay: () {},
          onSettings: () {},
          audio: audio,
          sfxEnabled: false,
        ),
        locale: const Locale('ru'),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Играть'));
    await tester.tap(find.text('Настройки'));
    await tester.pump();
    expect(audio.events, isEmpty);
  });

  test(
    'custom photo shade protects labels against the brightest background',
    () {
      const settings = AppSettings(
        themeCode: 'light',
        customBackgroundPath: 'photo.jpg',
      );
      final scheme = AppVisuals.themeFor(settings).colorScheme;
      final surface = Color.alphaBlend(AppVisuals.photoShade, Colors.white);
      for (final foreground in [
        scheme.onSurface,
        scheme.onSurfaceVariant,
        scheme.primary,
        Colors.amberAccent,
      ]) {
        final contrast =
            (foreground.computeLuminance() + 0.05) /
            (surface.computeLuminance() + 0.05);
        expect(
          contrast,
          greaterThanOrEqualTo(4.5),
          reason: '$foreground on $surface',
        );
      }
    },
  );

  testWidgets('themes and broken custom background path apply safely', (
    tester,
  ) async {
    final settings = AppSettingsController();
    await tester.pumpWidget(
      BlockGridApp(
        controller: GameController(rng: Random(1)),
        settings: settings,
      ),
    );
    await tester.pump();
    expect(
      Theme.of(tester.element(find.byType(MenuScreen))).brightness,
      Brightness.dark,
    );

    await settings.selectTheme('light');
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(MenuScreen))).brightness,
      Brightness.light,
    );
    expect(
      AppVisuals.systemUiOverlayStyle(const AppSettings(themeCode: 'light'))
          .statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      AppVisuals.systemUiOverlayStyle(const AppSettings(themeCode: 'dark'))
          .statusBarIconBrightness,
      Brightness.light,
    );

    await settings.selectTheme('gradient');
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(MenuScreen))).brightness,
      Brightness.dark,
    );
    expect(
      tester
          .widget<AppBackground>(find.byType(AppBackground))
          .settings
          .themeCode,
      'gradient',
    );

    await settings.selectTheme('light');
    await settings.setCustomBackgroundPath('/missing/bg.jpg');
    await tester.pumpAndSettle();
    final fallback = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('background-base')),
    );
    expect(fallback.decoration, AppVisuals.baseDecoration('dark'));
    expect(tester.takeException(), isNull);
    expect(
      Theme.of(tester.element(find.byType(MenuScreen))).brightness,
      Brightness.dark,
    );
    expect(
      tester
          .widget<AppBackground>(find.byType(AppBackground))
          .settings
          .customBackgroundPath,
      '/missing/bg.jpg',
    );
    expect(find.byType(Image), findsNothing);
    final photo = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('background-photo')),
    );
    final image = (photo.decoration as BoxDecoration).image!;
    expect(image.image, FileImage(File('/missing/bg.jpg')));
    expect(image.onError, isNotNull);
    expect(image.fit, BoxFit.cover);
    await settings.clearCustomBackground();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('background-photo')), findsNothing);
    expect(
      tester
          .widget<DecoratedBox>(find.byKey(const ValueKey('background-base')))
          .decoration,
      AppVisuals.baseDecoration('light'),
    );
    expect(
      Theme.of(tester.element(find.byType(MenuScreen))).brightness,
      Brightness.light,
    );
  });

  testWidgets(
    'reset dialog shows the record and scrolls on a short phone with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final code in ['ru', 'de', 'fr', 'pt_BR', 'pt', 'es', 'en']) {
        final game = GameController()..best = 123456;
        await tester.pumpWidget(
          localizedApp(
            locale: code == 'pt_BR' ? const Locale('pt', 'BR') : Locale(code),
            home: SettingsScreen(
              key: ValueKey(code),
              game: game,
              settings: AppSettingsController(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final icon = find.byIcon(Icons.delete_outline);
        await tester.scrollUntilVisible(
          icon,
          280,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(icon);
        await tester.pumpAndSettle();
        await tester.tap(icon);
        await tester.pumpAndSettle();
        final dialog = find.byType(AlertDialog);
        expect(
          find.descendant(of: dialog, matching: find.textContaining('123456')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: code);
        await tester.tap(
          find.descendant(of: dialog, matching: find.byType(TextButton)),
        );
        await tester.pumpAndSettle();
        expect(game.best, 123456);
        expect(dialog, findsNothing);
      }
    },
  );

  testWidgets('reset record cancel keeps best, confirm clears only best', (
    tester,
  ) async {
    final bestStore = FakeBestStore(50);
    final c = GameController(store: bestStore, rng: Random(1))..best = 50;
    final settingsStore = FakeSettingsStore(
      const AppSettings(
        hapticsEnabled: false,
        animationsEnabled: false,
        previewLinesEnabled: false,
        localeCode: 'de',
        sfxEnabled: false,
        musicEnabled: true,
        sfxVolume: 0.4,
        musicVolume: 0.6,
        themeCode: 'light',
      ),
    );
    final settings = AppSettingsController(store: settingsStore);
    await settings.load();
    await tester.pumpWidget(
      localizedApp(
        home: AppRoot(controller: c, settings: settings),
        locale: const Locale('ru'),
      ),
    );
    await tester.pump();
    expect(find.text('Рекорд: 50'), findsOneWidget);
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Сбросить рекорд'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Сбросить рекорд'));
    await tester.pumpAndSettle();
    expect(find.text('Сбросить рекорд?'), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(c.best, 50);
    expect(bestStore.value, 50);
    expect(bestStore.cleared, isFalse);

    bestStore.failClear = true;
    await tester.tap(find.text('Сбросить рекорд'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сбросить'));
    await tester.pumpAndSettle();
    expect(find.text('Не удалось сбросить рекорд.'), findsOneWidget);
    expect(c.best, 50);
    expect(bestStore.value, 50);
    bestStore.failClear = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Сбросить рекорд'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сбросить'));
    await tester.pumpAndSettle();
    expect(c.best, 0);
    expect(bestStore.value, 0);
    expect(bestStore.cleared, isTrue);
    await tester.tap(find.text('Сбросить рекорд'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(settingsStore.stored.hapticsEnabled, isFalse);
    expect(settingsStore.stored.animationsEnabled, isFalse);
    expect(settingsStore.stored.previewLinesEnabled, isFalse);
    expect(settingsStore.stored.localeCode, 'de');
    expect(settingsStore.stored.sfxEnabled, isFalse);
    expect(settingsStore.stored.musicEnabled, isTrue);
    expect(settingsStore.stored.sfxVolume, closeTo(0.4, 1e-9));
    expect(settingsStore.stored.musicVolume, closeTo(0.6, 1e-9));
    expect(settingsStore.stored.themeCode, 'light');
    expect(settingsStore.stored.customBackgroundPath, isEmpty);
    expect(settingsStore.stored.customPlaceSoundPath, isEmpty);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Рекорд: 50'), findsNothing);
  });

  testWidgets('settings fits narrow screen in every locale', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final code in ['ru', 'en', 'es', 'pt', 'pt_BR', 'de', 'fr']) {
      final locale = code == 'pt_BR' ? const Locale('pt', 'BR') : Locale(code);
      final c = GameController(rng: Random(1))..best = 123456;
      await tester.pumpWidget(
        localizedApp(
          home: KeyedSubtree(
            key: ValueKey(code),
            child: SettingsScreen(
              game: c,
              settings: AppSettingsController(
                initial: const AppSettings(themeCode: 'light'),
              ),
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'settings $code');
      await tester.tap(find.byIcon(Icons.language));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find
            .descendant(
              of: find.byType(SimpleDialog),
              matching: find.byType(ListTile),
            )
            .last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'language picker $code');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'difficulty picker $code');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      for (var step = 0; step < 8; step++) {
        await tester.drag(
          find.byType(ListView),
          const Offset(0, -400),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'scroll $code $step');
      }
      await tester.scrollUntilVisible(
        find.byIcon(Icons.delete_outline),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'dialog $code');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();
    }
  });
}
