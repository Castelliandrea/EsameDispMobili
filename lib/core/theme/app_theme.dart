import 'package:flutter/material.dart';

import '../../features/settings/application/local_settings_controller.dart';

class AppTheme {
  static const Color clubPrimary = Color(0xFF0B3D2E);
  static const Color clubSecondary = Color(0xFF1B7F5A);

  static Color primaryFor(AccentColor accent) {
    return switch (accent) {
      AccentColor.club => clubPrimary,
      AccentColor.green => const Color(0xFF1B7F5A),
      AccentColor.blue => const Color(0xFF1E4E8C),
      AccentColor.purple => const Color(0xFF5B3A8C),
      AccentColor.red => const Color(0xFF8C1D18),
      AccentColor.orange => const Color(0xFF9A4B00),
    };
  }

  static Color secondaryFor(AccentColor accent) {
    return switch (accent) {
      AccentColor.club => clubSecondary,
      AccentColor.green => const Color(0xFF0B3D2E),
      AccentColor.blue => const Color(0xFF2E6EB8),
      AccentColor.purple => const Color(0xFF8250C4),
      AccentColor.red => const Color(0xFFC43B33),
      AccentColor.orange => const Color(0xFFD97A1F),
    };
  }

  static ThemeData light(AccentColor accent) {
    final primary = primaryFor(accent);
    final secondary = secondaryFor(accent);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      secondary: secondary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF7F8FA),
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  static ThemeData dark(AccentColor accent) {
    final primary = primaryFor(accent);
    final secondary = secondaryFor(accent);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: secondary,
      secondary: primary,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
