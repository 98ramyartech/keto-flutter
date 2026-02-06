import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KetoTheme {
  // fast & clean palette
  static const primary = Color(0xFF111827); // Jet Black text/actions
  static const primaryLight = Color(0xFF374151);
  static const accent = Color(
    0xFF10B981,
  ); // Emerald Green for success/highlights
  static const accentLight = Color(0xFFD1FAE5);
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

    // Compact Typography
    final textTheme = GoogleFonts.interTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.inter(
        fontWeight: FontWeight.w800,
        color: primary,
        fontSize: 24,
      ),
      displayMedium: GoogleFonts.inter(
        fontWeight: FontWeight.w800,
        color: primary,
        fontSize: 22,
      ),
      displaySmall: GoogleFonts.inter(
        fontWeight: FontWeight.w700,
        color: primary,
        fontSize: 20,
      ),
      headlineLarge: GoogleFonts.inter(
        fontWeight: FontWeight.w800,
        color: primary,
        fontSize: 18,
      ),
      headlineMedium: GoogleFonts.inter(
        fontWeight: FontWeight.w700,
        color: primary,
        fontSize: 16,
      ),
      titleLarge: GoogleFonts.inter(
        fontWeight: FontWeight.w700,
        color: primary,
        fontSize: 15,
      ),
      titleMedium: GoogleFonts.inter(
        fontWeight: FontWeight.w600,
        color: primary,
        fontSize: 14,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 14,
        color: primaryLight,
      ), // Reduced from 16
      bodyMedium: GoogleFonts.inter(
        fontSize: 13,
        color: primaryLight,
      ), // Reduced from 14
      bodySmall: GoogleFonts.inter(fontSize: 11, color: primaryLight),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: primary, size: 20),
        titleTextStyle: TextStyle(
          color: primary,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        shape: Border(bottom: BorderSide(color: adminBorder)),
        toolbarHeight: 48, // Reduced height
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0, // No shadow for max performance
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: adminBorder), // Subtle border instead
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ), // Reduced padding
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgInput,
        isDense: true, // Compact inputs
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: adminBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: adminBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: primary, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
      dividerTheme: const DividerThemeData(color: adminBorder, thickness: 1),
      listTileTheme: const ListTileThemeData(
        visualDensity: VisualDensity.compact,
        dense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        minLeadingWidth: 24,
      ),
    );
  }

  // Simplified "Fast" Card
  static BoxDecoration glassCard() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: adminBorder),
    // Removed expensive blurs and shadows
  );
}
