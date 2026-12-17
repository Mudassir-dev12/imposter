import 'package:flutter/material.dart';

/// Warm cream & golden retro editorial theme matching the design system.
class AppTheme {
  // Brand colors
  static const Color creamBackground = Color(0xFFFCF7EB);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color goldenYellow = Color(0xFFF9D371);
  static const Color goldenBorder = Color(0xFFEED8A1);
  static const Color lightYellow = Color(0xFFFFF9E6);
  static const Color charcoalNavy = Color(0xFF181F26);
  static const Color mutedGrey = Color(0xFF6B7280);
  static const Color softBorder = Color(0xFFE5DAC4);
  static const Color darkBorder = Color(0xFF181F26);

  // Faction Colors
  static const Color crewColor = Color(0xFF0D9488);
  static const Color crewBackground = Color(0xFFE6F4F1);
  static const Color impostorColor = Color(0xFFE11D48);
  static const Color impostorBackground = Color(0xFFFDE8EB);

  // Aliases for compatibility
  static const Color background = creamBackground;
  static const Color surface = cardWhite;
  static const Color surfaceElevated = cardWhite;
  static const Color primary = goldenYellow;
  static const Color primaryLight = goldenYellow;
  static const Color accent = goldenYellow;
  static const Color textPrimary = charcoalNavy;
  static const Color textSecondary = mutedGrey;
  static const Color border = softBorder;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: creamBackground,
      primaryColor: goldenYellow,
      colorScheme: const ColorScheme.light(
        primary: goldenYellow,
        secondary: charcoalNavy,
        surface: cardWhite,
        error: impostorColor,
        onPrimary: charcoalNavy,
        onSecondary: cardWhite,
        onSurface: charcoalNavy,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: charcoalNavy,
        iconTheme: IconThemeData(color: charcoalNavy),
        titleTextStyle: TextStyle(
          color: charcoalNavy,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: goldenBorder, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldenYellow,
          foregroundColor: charcoalNavy,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: cardWhite,
          foregroundColor: charcoalNavy,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          side: const BorderSide(color: darkBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: charcoalNavy,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder, width: 2),
        ),
        hintStyle: const TextStyle(
          color: mutedGrey,
          fontSize: 15,
          fontWeight: FontWeight.normal,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }

  // Alias for backward compatibility
  static ThemeData get darkTheme => lightTheme;
}
