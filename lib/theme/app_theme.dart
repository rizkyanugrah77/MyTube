import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// YouTube-style Application Theme definitions
class AppTheme {
  // Brand & Core Colors
  static const Color primaryRed = Color(0xFFFF0000);
  static const Color darkBg = Color(0xFF0F0F0F);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkCard = Color(0xFF272727);
  static const Color amoledBg = Color(0xFF000000);
  static const Color amoledSurface = Color(0xFF121212);
  static const Color amoledCard = Color(0xFF1E1E1E);

  // Common UI Colors
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFAAAAAA);
  static const Color iconColor = Colors.white;
  static const Color dividerColor = Color(0xFF272727);
  static const Color chipBackground = Color(0xFF272727);
  static const Color chipSelectedBackground = Colors.white;

  /// Dark YouTube Theme
  static ThemeData get darkTheme {
    return _buildTheme(
      scaffoldBg: darkBg,
      surfaceColor: darkSurface,
      cardColor: darkCard,
      appBarBg: darkBg,
      bottomNavBg: darkBg,
    );
  }

  /// AMOLED YouTube Theme (Pure Black)
  static ThemeData get amoledTheme {
    return _buildTheme(
      scaffoldBg: amoledBg,
      surfaceColor: amoledSurface,
      cardColor: amoledCard,
      appBarBg: amoledBg,
      bottomNavBg: amoledBg,
    );
  }

  static ThemeData _buildTheme({
    required Color scaffoldBg,
    required Color surfaceColor,
    required Color cardColor,
    required Color appBarBg,
    required Color bottomNavBg,
  }) {
    final baseTextTheme = ThemeData.dark().textTheme;
    final robotoTextTheme = GoogleFonts.robotoTextTheme(baseTextTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    final colorScheme = ColorScheme.dark(
      primary: primaryRed,
      onPrimary: Colors.white,
      secondary: primaryRed,
      onSecondary: Colors.white,
      surface: surfaceColor,
      onSurface: textPrimary,
      error: const Color(0xFFCF6679),
      onError: Colors.black,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: scaffoldBg,
      primaryColor: primaryRed,
      colorScheme: colorScheme,
      textTheme: robotoTextTheme,
      dividerColor: dividerColor,
      splashColor: Colors.white10,
      highlightColor: Colors.white10,

      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        iconTheme: const IconThemeData(color: iconColor),
        actionsIconTheme: const IconThemeData(color: iconColor),
        titleTextStyle: GoogleFonts.roboto(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: bottomNavBg,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.white,
        unselectedItemColor: textSecondary,
        selectedLabelStyle: GoogleFonts.roboto(
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: GoogleFonts.roboto(
          fontSize: 10,
          fontWeight: FontWeight.w400,
        ),
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: chipBackground,
        disabledColor: chipBackground.withValues(alpha: 0.5),
        selectedColor: chipSelectedBackground,
        secondarySelectedColor: primaryRed,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: GoogleFonts.roboto(
          color: textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: GoogleFonts.roboto(
          color: Colors.black,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        brightness: Brightness.dark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide.none,
        ),
        showCheckmark: false,
      ),

      // Icon Theme
      iconTheme: const IconThemeData(
        color: iconColor,
        size: 24,
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        hintStyle: GoogleFonts.roboto(color: textSecondary, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: dividerColor, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Colors.white38, width: 1.0),
        ),
      ),

      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          textStyle:
              GoogleFonts.roboto(fontWeight: FontWeight.w600, fontSize: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),

      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          textStyle:
              GoogleFonts.roboto(fontWeight: FontWeight.w500, fontSize: 14),
        ),
      ),
    );
  }
}
