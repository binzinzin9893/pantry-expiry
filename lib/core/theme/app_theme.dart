import 'package:material_ui/material_ui.dart';

/// Shared visual theme for every app built on this scaffold.
///
/// Feature code must use these themes instead of creating its own top-level
/// [ThemeData], so later apps can inherit the same light/dark behaviour.
class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D32),
      brightness: brightness,
    );

    return ThemeData(
      colorScheme: colorScheme,
      // Bundled in pubspec.yaml (assets/fonts). One font family for the
      // whole app so Vietnamese text renders with full, correctly
      // stacked diacritics everywhere instead of depending on the
      // device's stock font.
      fontFamily: 'BeVietnamPro',
      useMaterial3: true,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      listTileTheme: ListTileThemeData(iconColor: colorScheme.primary),
    );
  }
}
