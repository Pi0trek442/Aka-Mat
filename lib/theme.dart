import 'package:flutter/material.dart';

class AppTheme {
  static const Color darkSquare = Color(0xFF769656);
  static const Color lightSquare = Color(0xFFEEEED2);
  static const Color primaryDark = Color(0xFF1E1E24);
  static const Color accentGold = Color(0xFFF7C844);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: primaryDark,
      colorScheme: const ColorScheme.dark(
        primary: accentGold,
        surface: Color(0xFF2B2D42),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF2B2D42),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
