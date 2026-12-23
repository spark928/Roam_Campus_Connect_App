import 'package:flutter/material.dart';

class AppTheme {
  static const Color background = Color(0xFF0B0916);
  static const Color surface = Color(0xFF1A1230);
  static const Color accent = Color(0xFFFF38B8);
  static const Color purple = Color(0xFF8B42FF);
  static const Color cyan = Color(0xFF27DFFF);
  static const Color missionGreen = Color(0xFFB5F36D);

  static const Color primaryText = Color(0xFFF5F0FF);
  static const Color secondaryText = Color(0xFFA49AB8);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,

      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: cyan,
        surface: surface,
        onPrimary: Colors.white,
        onSurface: primaryText,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: primaryText,
        elevation: 0,
      ),

      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: primaryText),
        bodyMedium: TextStyle(color: primaryText),
        bodySmall: TextStyle(color: secondaryText),
      ),
    );
  }
}
