import 'package:flutter/material.dart';

class AppFonts {
  static const String vazir = 'Vazirmatn';

  static TextStyle heading({double size = 18, Color color = Colors.white}) {
    return TextStyle(
      fontFamily: vazir,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
    );
  }

  static const TextStyle persianHeading1 = TextStyle(
    fontFamily: vazir,
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  static const TextStyle persianHeading2 = TextStyle(
    fontFamily: vazir,
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  static const TextStyle persianHeading3 = TextStyle(
    fontFamily: vazir,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  static const TextStyle persianBodyLarge = TextStyle(
    fontFamily: vazir,
    fontSize: 14,
    color: Colors.white70,
  );

  static const TextStyle persianBodyMedium = TextStyle(
    fontFamily: vazir,
    fontSize: 12,
    color: Colors.white70,
  );

  static const TextStyle persianBodySmall = TextStyle(
    fontFamily: vazir,
    fontSize: 10,
    color: Color(0xFF64748B),
  );

  static const TextStyle persianButtonText = TextStyle(
    fontFamily: vazir,
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  static TextStyle body({double size = 13, Color color = Colors.white}) {
    return TextStyle(
      fontFamily: vazir,
      fontSize: size,
      fontWeight: FontWeight.w400,
      color: color,
    );
  }

  static TextStyle label({double size = 11, Color color = const Color(0xFF94A3B8)}) {
    return TextStyle(
      fontFamily: vazir,
      fontSize: size,
      fontWeight: FontWeight.w400,
      color: color,
    );
  }

  static TextStyle number({double size = 12, Color color = const Color(0xFF3B82F6)}) {
    return TextStyle(
      fontFamily: vazir,
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: color,
    );
  }
}

/// ============ 5 COMPLETE THEMES FOR SCADA SYSTEM ============

class AppTheme {
  /// 1️⃣ DARK THEME (Classic SCADA Dark)
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0F172A),
      fontFamily: AppFonts.vazir,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF3B82F6),
        secondary: Color(0xFF10B981),
        surface: Color(0xFF1E293B),
        error: Color(0xFFEF4444),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Color(0xFFE2E8F0),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E293B),
        foregroundColor: Color(0xFFE2E8F0),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.vazir,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFFE2E8F0),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E293B),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF334155)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0F172A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
        hintStyle: TextStyle(color: const Color(0xFF64748B).withValues(alpha: 0.5)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF3B82F6),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: AppFonts.vazir,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF3B82F6),
          textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
        ),
      ),
      dropdownMenuTheme: const DropdownMenuThemeData(
        textStyle: TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF1E293B),
      ),
      dividerColor: const Color(0xFF334155),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF334155),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E293B),
        contentTextStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF334155)),
        ),
        textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, color: Colors.white),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF1E293B),
        selectedColor: const Color(0xFF3B82F6).withValues(alpha: 0.3),
        labelStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 11),
        side: const BorderSide(color: Color(0xFF334155)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 10, color: Colors.white),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFFE2E8F0)),
        headlineMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFFE2E8F0)),
        titleLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFE2E8F0)),
        titleMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFFE2E8F0)),
        bodyLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, color: Color(0xFFE2E8F0)),
        bodyMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, color: Color(0xFFCBD5E1)),
        bodySmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 11, color: Color(0xFF94A3B8)),
        labelSmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 10, color: Color(0xFF64748B)),
      ),
    );
  }

  /// 2️⃣ MIDNIGHT THEME (Deep Purple/Dark)
  static ThemeData get midnightTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF1A1A2E),
      fontFamily: AppFonts.vazir,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFE94560),
        secondary: Color(0xFF0F3460),
        surface: Color(0xFF16213E),
        error: Color(0xFFE94560),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Color(0xFFEEEEEE),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF16213E),
        foregroundColor: Color(0xFFEEEEEE),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.vazir,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFFEEEEEE),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF16213E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: const Color(0xFF0F3460).withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: const Color(0xFF0F3460).withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: const Color(0xFF0F3460).withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE94560), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF9B9B9B)),
        hintStyle: TextStyle(color: const Color(0xFF6B6B8B).withValues(alpha: 0.5)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE94560),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF16213E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerColor: const Color(0xFF0F3460),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF16213E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: const Color(0xFF0F3460).withValues(alpha: 0.5)),
        ),
        textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, color: Colors.white),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF16213E),
        contentTextStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF16213E),
        selectedColor: const Color(0xFFE94560).withValues(alpha: 0.3),
        labelStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 11),
        side: BorderSide(color: const Color(0xFF0F3460).withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFFEEEEEE)),
        headlineMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFFEEEEEE)),
        titleLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFEEEEEE)),
        titleMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFFEEEEEE)),
        bodyLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, color: Color(0xFFEEEEEE)),
        bodyMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, color: Color(0xFFCCCCDD)),
        bodySmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 11, color: Color(0xFF9B9B9B)),
        labelSmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 10, color: Color(0xFF6B6B8B)),
      ),
    );
  }

  /// 3️⃣ LIGHT THEME (Clean White/Blue)
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      fontFamily: AppFonts.vazir,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF2563EB),
        secondary: Color(0xFF059669),
        surface: Color(0xFFFFFFFF),
        error: Color(0xFFDC2626),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Color(0xFF1E293B),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFFFFF),
        foregroundColor: Color(0xFF1E293B),
        elevation: 1,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.vazir,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1E293B),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFFFFFFFF),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF64748B)),
        hintStyle: TextStyle(color: const Color(0xFF94A3B8).withValues(alpha: 0.5)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerColor: const Color(0xFFE2E8F0),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, color: Color(0xFF1E293B)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E293B),
        contentTextStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFF8FAFC),
        selectedColor: const Color(0xFF2563EB).withValues(alpha: 0.3),
        labelStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 11),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
        headlineMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
        titleLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
        titleMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1E293B)),
        bodyLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, color: Color(0xFF334155)),
        bodyMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, color: Color(0xFF475569)),
        bodySmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 11, color: Color(0xFF64748B)),
        labelSmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 10, color: Color(0xFF94A3B8)),
      ),
    );
  }

  /// 4️⃣ INDUSTRIAL THEME (Dark Grey/Green - Industrial Look)
  static ThemeData get industrialTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF2D3436),
      fontFamily: AppFonts.vazir,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF00B894),
        secondary: Color(0xFF636E72),
        surface: Color(0xFF353B48),
        error: Color(0xFFD63031),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Color(0xFFDFE6E9),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF353B48),
        foregroundColor: Color(0xFFDFE6E9),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.vazir,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFFDFE6E9),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF353B48),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: const Color(0xFF636E72).withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2D3436),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: const Color(0xFF636E72).withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: const Color(0xFF636E72).withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFF00B894), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFFB2BEC3)),
        hintStyle: TextStyle(color: const Color(0xFF636E72).withValues(alpha: 0.5)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00B894),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF353B48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerColor: const Color(0xFF636E72).withValues(alpha: 0.3),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF353B48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: const Color(0xFF636E72).withValues(alpha: 0.5)),
        ),
        textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, color: Color(0xFFDFE6E9)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF353B48),
        contentTextStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF353B48),
        selectedColor: const Color(0xFF00B894).withValues(alpha: 0.3),
        labelStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 11),
        side: BorderSide(color: const Color(0xFF636E72).withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFFDFE6E9)),
        headlineMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFFDFE6E9)),
        titleLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFFDFE6E9)),
        titleMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFFDFE6E9)),
        bodyLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, color: Color(0xFFDFE6E9)),
        bodyMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, color: Color(0xFFB2BEC3)),
        bodySmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 10, color: Color(0xFF636E72)),
        labelSmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 9, color: Color(0xFF636E72)),
      ),
    );
  }

  /// 5️⃣ OCEAN THEME (Deep Blue/Aqua)
  static ThemeData get oceanTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0C2461),
      fontFamily: AppFonts.vazir,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF78E08F),
        secondary: Color(0xFF4A69BD),
        surface: Color(0xFF1E3799),
        error: Color(0xFFF8A5C2),
        onPrimary: Color(0xFF0C2461),
        onSecondary: Colors.white,
        onSurface: Color(0xFF82CCDD),
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E3799),
        foregroundColor: Color(0xFF82CCDD),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.vazir,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF82CCDD),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E3799),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: const Color(0xFF4A69BD).withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0C2461),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: const Color(0xFF4A69BD).withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: const Color(0xFF4A69BD).withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF78E08F), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF82CCDD)),
        hintStyle: TextStyle(color: const Color(0xFF4A69BD).withValues(alpha: 0.5)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF78E08F),
          foregroundColor: const Color(0xFF0C2461),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1E3799),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerColor: const Color(0xFF4A69BD).withValues(alpha: 0.3),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF1E3799),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: const Color(0xFF4A69BD).withValues(alpha: 0.5)),
        ),
        textStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12, color: Color(0xFF82CCDD)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E3799),
        contentTextStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF1E3799),
        selectedColor: const Color(0xFF78E08F).withValues(alpha: 0.3),
        labelStyle: const TextStyle(fontFamily: AppFonts.vazir, fontSize: 11),
        side: BorderSide(color: const Color(0xFF4A69BD).withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF82CCDD)),
        headlineMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF82CCDD)),
        titleLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF82CCDD)),
        titleMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF82CCDD)),
        bodyLarge: TextStyle(fontFamily: AppFonts.vazir, fontSize: 14, color: Color(0xFF82CCDD)),
        bodyMedium: TextStyle(fontFamily: AppFonts.vazir, fontSize: 13, color: Color(0xFF78E08F)),
        bodySmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 11, color: Color(0xFF4A69BD)),
        labelSmall: TextStyle(fontFamily: AppFonts.vazir, fontSize: 10, color: Color(0xFF4A69BD)),
      ),
    );
  }

  /// Get ThemeData by theme ID
  static ThemeData getThemeById(String id) {
    switch (id) {
      case 'dark':
        return darkTheme;
      case 'midnight':
        return midnightTheme;
      case 'light':
        return lightTheme;
      case 'industrial':
        return industrialTheme;
      case 'ocean':
        return oceanTheme;
      default:
        return darkTheme;
    }
  }
}
