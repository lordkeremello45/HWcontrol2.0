import 'package:flutter/material.dart';

/// Monochrome ULTRA_REVAMP-inspired theme for HWcontrol2.0.
///
/// This theme is opt-in and must only be selected by the ULTRAKILL style.
class HWControlUltrakillTheme {
  HWControlUltrakillTheme._();

  static const Color background = Color(0xFF080808);
  static const Color surface = Color(0xFF121212);
  static const Color elevatedSurface = Color(0xFF1C1C1C);
  static const Color border = Color(0xFF555555);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFA0A0A0);
  static const Color disabledText = Color(0xFF666666);
  static const Color warning = Color(0xFFFFC247);
  static const Color error = Color(0xFFFF5252);
  static const Color success = Color(0xFF66BB6A);

  static ThemeData build() {
    const scheme = ColorScheme.dark(
      primary: primaryText,
      onPrimary: background,
      secondary: primaryText,
      onSecondary: background,
      surface: surface,
      onSurface: primaryText,
      error: error,
      onError: background,
      outline: border,
      outlineVariant: Color(0xFF303030),
      surfaceContainerHighest: elevatedSurface,
    );

    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      dividerColor: border,
      useMaterial3: true,
      textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: primaryText,
            displayColor: primaryText,
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: primaryText,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: primaryText, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryText,
          foregroundColor: background,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryText,
          side: const BorderSide(color: border),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
    );
  }
}
