import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // 🎨 PREMIUM SAAS PALETTE
  static const Color primaryColor = Color(0xFF4F46E5); // Indigo 600
  static const Color primaryDark = Color(0xFF4338CA); // Indigo 700
  static const Color secondaryColor = Color(0xFF10B981); // Emerald 500
  
  static const Color backgroundColor = Color(0xFFF3F4F6); // Neutral Gray 100
  static const Color surfaceColor = Colors.white;
  static const Color borderColor = Color(0xFFE5E7EB); // Gray 200
  static const Color errorColor = Color(0xFFEF4444); // Red 500
  
  static const Color textPrimary = Color(0xFF111827); // Deep Gray 900
  static const Color textSecondary = Color(0xFF4B5563); // Gray 600

  // ☀️ LIGHT THEME
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      surface: surfaceColor,
      background: backgroundColor,
      error: errorColor,
      onPrimary: Colors.white,
      onSurface: textPrimary,
      onBackground: textPrimary,
    ),
    scaffoldBackgroundColor: const Color(0xFFFAFAFA),
    visualDensity: VisualDensity.adaptivePlatformDensity,
    
    // TYPOGRAPHY
    textTheme: GoogleFonts.interTextTheme().copyWith(
      displayLarge: GoogleFonts.inter(
        fontSize: 40, 
        fontWeight: FontWeight.w800, 
        color: textPrimary,
        letterSpacing: -1.0,
        height: 1.2,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 32, 
        fontWeight: FontWeight.w700, 
        color: textPrimary,
        letterSpacing: -0.5,
      ),
      displaySmall: GoogleFonts.inter(
        fontSize: 24, 
        fontWeight: FontWeight.w700, 
        color: textPrimary,
        letterSpacing: -0.5,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18, 
        fontWeight: FontWeight.w600, 
        color: textPrimary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16, 
        fontWeight: FontWeight.w500, 
        color: textPrimary,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 17, 
        color: const Color(0xFF374151), 
        height: 1.8,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 15, 
        color: textSecondary, 
        height: 1.6,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14, 
        fontWeight: FontWeight.w600, 
        letterSpacing: 0.1,
      ),
    ),

    // APP BAR
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: textPrimary,
      elevation: 0,
      centerTitle: false,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.2,
      ),
      iconTheme: IconThemeData(color: textPrimary, size: 22),
    ),

    // CARD
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),

    // INPUT
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor),
      ),
      hintStyle: GoogleFonts.inter(color: Color(0xFF9CA3AF), fontSize: 14),
      labelStyle: GoogleFonts.inter(color: textSecondary, fontSize: 14),
    ),

    // BUTTONS
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: primaryColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: textPrimary,
        side: const BorderSide(color: borderColor),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryColor,
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    // CHIP
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: primaryColor.withOpacity(0.1),
      labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: textSecondary),
      secondaryLabelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: primaryColor),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderColor),
      ),
    ),
  );

  // 🌙 DARK THEME
  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      brightness: Brightness.dark,
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      surface: const Color(0xFF0F172A), // Slate 900
      background: const Color(0xFF020617), // Slate 950
      error: errorColor,
      onPrimary: Colors.white,
      onSurface: const Color(0xFFF8FAFC), // Slate 50
      onBackground: const Color(0xFFF8FAFC),
    ),
    scaffoldBackgroundColor: const Color(0xFF020617),
    
    // TYPOGRAPHY (Dark)
    textTheme: GoogleFonts.interTextTheme().copyWith(
      displayLarge: GoogleFonts.inter(fontSize: 40, fontWeight: FontWeight.w800, color: const Color(0xFFF8FAFC), letterSpacing: -1.0, height: 1.2),
      displayMedium: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w700, color: const Color(0xFFF8FAFC), letterSpacing: -0.5),
      bodyLarge: GoogleFonts.inter(fontSize: 17, color: const Color(0xFFCBD5E1), height: 1.8),
      bodyMedium: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF94A3B8), height: 1.6),
    ),

    // APP BAR (Dark)
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Color(0xFFF8FAFC),
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFFF8FAFC)),
      iconTheme: IconThemeData(color: Color(0xFFF8FAFC)),
    ),

    // CARD (Dark)
    cardTheme: CardThemeData(
      color: const Color(0xFF1E293B), // Slate 800
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    // INPUT (Dark)
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E293B),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF334155))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF334155))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: primaryColor, width: 1.5)),
      hintStyle: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 14),
    ),
  );
}
