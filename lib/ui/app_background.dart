import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/settings_store.dart';

class AppVisuals {
  // Matches Android's launch_surface while local preferences are loading.
  static const darkSurface = Color(0xFF17232B);

  // Keep small labels legible even over a completely white photograph.
  static const photoShade = Color(0xB5000000);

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
        return const BoxDecoration(color: darkSurface);
    }
  }
}

class AppBackground extends StatelessWidget {
  final AppSettings settings;
  final Widget child;

  const AppBackground({super.key, required this.settings, required this.child});

  @override
  Widget build(BuildContext context) {
    final path = settings.customBackgroundPath;
    // A custom photo uses light text, even if the previous theme was light.
    // Keep a dark surface behind it while loading and on decode failure.
    final base = AppVisuals.baseDecoration(
      path.isEmpty ? settings.themeCode : 'dark',
    );
    return DecoratedBox(
      key: const ValueKey('background-base'),
      decoration: base,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (path.isNotEmpty)
            DecoratedBox(
              key: const ValueKey('background-photo'),
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: FileImage(File(path)),
                  fit: BoxFit.cover,
                  colorFilter: const ColorFilter.mode(
                    AppVisuals.photoShade,
                    BlendMode.srcOver,
                  ),
                  // A deleted or unreadable photo leaves the base visible.
                  onError: (_, _) {},
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}
