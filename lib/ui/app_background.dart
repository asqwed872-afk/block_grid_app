import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/settings_store.dart';

class AppVisuals {
  static bool usesDarkPalette(AppSettings settings) {
    return settings.themeCode != 'light' ||
        settings.customBackgroundPath.isNotEmpty;
  }

  static ThemeData themeFor(AppSettings settings) {
    final brightness = usesDarkPalette(settings)
        ? Brightness.dark
        : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4CAF93),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: null,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static Color bestScoreColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? Colors.amberAccent
        : const Color(0xFF8A5A00);
  }

  static SystemUiOverlayStyle systemUiOverlayStyle(AppSettings settings) {
    if (usesDarkPalette(settings)) {
      return const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.light,
      );
    }
    return const SystemUiOverlayStyle(
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.dark,
    );
  }

  static BoxDecoration baseDecoration(String themeCode) {
    switch (themeCode) {
      case 'light':
        return const BoxDecoration(color: Color(0xFFF1F5F8));
      case 'gradient':
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B2F4B), Color(0xFF1F5D62)],
          ),
        );
      default:
        return const BoxDecoration(color: Color(0xFF17232B));
    }
  }
}

class AppBackground extends StatelessWidget {
  final AppSettings settings;
  final Widget child;

  const AppBackground({
    super.key,
    required this.settings,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final base = AppVisuals.baseDecoration(settings.themeCode);
    final path = settings.customBackgroundPath;
    if (path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(decoration: base),
            Image.file(
              file,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            const ColoredBox(color: Color(0x8C000000)),
            child,
          ],
        );
      }
    }
    return DecoratedBox(decoration: base, child: child);
  }
}
