import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KetoTheme {
  // fast & clean palette
  static const primary = Color(0xFF231F20); // Jet Black text/actions
  static const primaryLight = Color(0xFF2C2416);
  static const accent = Color(0xFFC68A53); // Premium bronze/gold (Restored)
  static const accentLight = Color(0xFFE5BFA0);
  static const bgMain = Color(0xFFFFFFFF); // Pure White
  static const bgCard = Color(0xFFFFFFFF); // Pure White
  static const bgInput = Color(0xFFF9FAFB); // Very light gray for inputs
  static const adminShell = Color(
    0xFFF9FAFB,
  ); // Light gray background for shell
  static const adminSurface = Color(0xFFFFFFFF);
  static const adminBorder = Color(0xFFE5E7EB); // Subtle border

  static ThemeData buildTheme() {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bgMain,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: accent,
        surface: bgCard,
        brightness: Brightness.light,
      ),
    );

    final textTheme = GoogleFonts.interTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.inter(
        fontWeight: FontWeight.w800,
        color: primary,
      ),
      displayMedium: GoogleFonts.inter(
        fontWeight: FontWeight.w800,
        color: primary,
      ),
      displaySmall: GoogleFonts.inter(
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      headlineLarge: GoogleFonts.inter(
        fontWeight: FontWeight.w800,
        color: primary,
      ),
      headlineMedium: GoogleFonts.inter(
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleLarge: GoogleFonts.inter(
        fontWeight: FontWeight.w700,
        color: primary,
      ),
      titleMedium: GoogleFonts.inter(
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: GoogleFonts.inter(fontSize: 16, color: primaryLight),
      bodyMedium: GoogleFonts.inter(fontSize: 14, color: primaryLight),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: primary),
        titleTextStyle: TextStyle(
          color: primary,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        shape: Border(bottom: BorderSide(color: adminBorder)),
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0, // No shadow for max performance
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: adminBorder), // Subtle border instead
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgInput,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: adminBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: adminBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
      dividerTheme: const DividerThemeData(color: adminBorder, thickness: 1),
    );
  }

  // Simplified "Fast" Card
  static BoxDecoration glassCard() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: adminBorder),
    // Removed expensive blurs and shadows
  );
}
