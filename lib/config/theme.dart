import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Pure Black Surface Hierarchy
  static const Color space950 = Color(0xFF000000); // App Canvas
  static const Color space900 = Color(0xFF09090B); // Elevated Surface / Nav / Sheet
  static const Color space850 = Color(0xFF101012); // Primary Card Surface
  static const Color space800 = Color(0xFF1A1A1D); // Elevated Pill / Track / Divider

  // Card & Input Surfaces
  static const Color inputFill = Color(0xFF0A0A0C); // Recessed Input Well
  static const Color glassFill = Color(0xFF0C0C0E);
  static const Color glassFillTop = Color(0xFF131316);
  static const Color glassFillBottom = Color(0xFF08080A);

  // Hairline Borders
  static const Color borderSubtle = Color(0x17FFFFFF);
  static const Color borderBright = Color(0x2EFFFFFF);

  // Blue Accent Scale
  static const Color electric400 = Color(0xFF60A5FA); // Brand Inline AI & Highlights
  static const Color electric500 = Color(0xFF3B82F6);
  static const Color electric600 = Color(0xFF2563EB);
  static const Color electric700 = Color(0xFF1D4ED8);
  static const Color electric800 = Color(0xFF1E40AF);
  static const Color electric900 = Color(0xFF172554);

  // Secondary accents stay in the blue family.
  static const Color indigo400 = Color(0xFF93B4FF);
  static const Color cyan400 = Color(0xFF7DB4FF);
  static const Color violet400 = Color(0xFFA5C8FF);

  // Semantic Status Tokens
  static const Color emerald400 = Color(0xFF34D399);
  static const Color emerald500 = Color(0xFF10B981);

  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber500 = Color(0xFFF59E0B);

  static const Color rose400 = Color(0xFFFB7185);
  static const Color rose500 = Color(0xFFF43F5E);

  // Typography Neutrals
  static const Color slate200 = Color(0xFFE4E4E7);
  static const Color slate300 = Color(0xFFD4D4D8);
  static const Color slate400 = Color(0xFFA1A1AA);
  static const Color slate500 = Color(0xFF71717A);
}

class ResumePresetColor {
  final String name;
  final String hex;
  const ResumePresetColor(this.name, this.hex);
}

const List<ResumePresetColor> kResumePresetColors = [
  ResumePresetColor('Royal Blue', '#2563eb'),
  ResumePresetColor('Obsidian Slate', '#0f172a'),
  ResumePresetColor('Emerald Teal', '#059669'),
  ResumePresetColor('Electric Violet', '#7c3aed'),
  ResumePresetColor('Ocean Cyan', '#0284c7'),
  ResumePresetColor('Crimson Rose', '#e11d48'),
  ResumePresetColor('Amber Gold', '#d97706'),
  ResumePresetColor('Graphite Grey', '#334155'),
];

class ResumeThemePalette {
  final Color primary;
  final Color dark;
  final Color darker;
  final Color lightBg;
  final Color borderLight;
  final String hex;

  const ResumeThemePalette({
    required this.primary,
    required this.dark,
    required this.darker,
    required this.lightBg,
    required this.borderLight,
    required this.hex,
  });
}

Color parseHexColor(String hexColor, {Color fallback = const Color(0xFF2563EB)}) {
  try {
    var clean = hexColor.trim().replaceAll('#', '');
    if (clean.length == 3) {
      clean = clean.split('').map((c) => '$c$c').join();
    }
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    if (clean.length == 8) {
      return Color(int.parse(clean, radix: 16));
    }
    return fallback;
  } catch (_) {
    return fallback;
  }
}

String colorToHex(Color color) {
  final r = (color.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final g = (color.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final b = (color.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#$r$g$b'.toLowerCase();
}

Color _darken(Color color, double factor) {
  final r = ((color.r * 255) * (1 - factor)).round().clamp(0, 255);
  final g = ((color.g * 255) * (1 - factor)).round().clamp(0, 255);
  final b = ((color.b * 255) * (1 - factor)).round().clamp(0, 255);
  return Color.fromARGB(255, r, g, b);
}

Color _blendWithWhite(Color color, double whiteRatio) {
  final r = ((color.r * 255) * (1 - whiteRatio) + 255 * whiteRatio).round().clamp(0, 255);
  final g = ((color.g * 255) * (1 - whiteRatio) + 255 * whiteRatio).round().clamp(0, 255);
  final b = ((color.b * 255) * (1 - whiteRatio) + 255 * whiteRatio).round().clamp(0, 255);
  return Color.fromARGB(255, r, g, b);
}

ResumeThemePalette getThemePalette(String hexColor) {
  final primary = parseHexColor(hexColor);
  return ResumeThemePalette(
    primary: primary,
    dark: _darken(primary, 0.18),
    darker: _darken(primary, 0.45),
    lightBg: _blendWithWhite(primary, 0.90),
    borderLight: _blendWithWhite(primary, 0.70),
    hex: colorToHex(primary),
  );
}

class AppTheme {
  static ThemeData get darkTheme {
    final baseText = GoogleFonts.interTextTheme(
      ThemeData.dark().textTheme,
    ).apply(
      bodyColor: AppColors.slate200,
      displayColor: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.space950,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.electric500,
        secondary: AppColors.electric400,
        surface: AppColors.space900,
        surfaceContainerHighest: AppColors.space850,
        error: AppColors.rose500,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.slate200,
      ),
      textTheme: baseText,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.space950,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.space950,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.space900,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        alignLabelWithHint: true,
        hintStyle: const TextStyle(
          color: AppColors.slate500,
          fontSize: 13.6,
          height: 1.45,
        ),
        labelStyle: const TextStyle(color: AppColors.slate400, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.electric500, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.rose500, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.rose400, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.08),
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.space800,
        contentTextStyle: GoogleFonts.inter(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.electric400.withValues(alpha: 0.35)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
