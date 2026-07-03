import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

// Syne  — display, headings, numbers, brand
// Inter — body, labels, captions, form text

class AppTheme {
  AppTheme._();

  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accent,
          secondary: AppColors.green,
          surface: AppColors.surface,
          error: AppColors.red,
          onPrimary: Colors.white,
          onSurface: AppColors.text,
        ),
        fontFamily: 'Syne',
        textTheme: const TextTheme(
          // ── Display (Syne) ────────────────────────────────────────────
          displayLarge:  TextStyle(fontFamily: 'Syne', fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -1),
          displayMedium: TextStyle(fontFamily: 'Syne', fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -0.5),
          displaySmall:  TextStyle(fontFamily: 'Syne', fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.text),

          // ── Headline (Syne) ───────────────────────────────────────────
          headlineLarge:  TextStyle(fontFamily: 'Syne', fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text),
          headlineMedium: TextStyle(fontFamily: 'Syne', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
          headlineSmall:  TextStyle(fontFamily: 'Syne', fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.text),

          // ── Title (Syne) ──────────────────────────────────────────────
          titleLarge:  TextStyle(fontFamily: 'Syne', fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
          titleMedium: TextStyle(fontFamily: 'Syne', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text),
          titleSmall:  TextStyle(fontFamily: 'Syne', fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text),

          // ── Body (Inter) ──────────────────────────────────────────────
          bodyLarge:  TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w400, color: AppColors.text),
          bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.text2),
          bodySmall:  TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.text3),

          // ── Label (Inter) ─────────────────────────────────────────────
          labelLarge:  TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.text),
          labelMedium: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.text2),
          labelSmall:  TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.text3),
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.text3),
          labelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.text2),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.accent),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
            elevation: 0,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.text2,
            side: const BorderSide(color: AppColors.border2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.bg2,
          elevation: 0,
          titleTextStyle: TextStyle(fontFamily: 'Syne', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
          iconTheme: IconThemeData(color: AppColors.text2),
        ),
        drawerTheme: const DrawerThemeData(backgroundColor: AppColors.bg2),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.bg2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.surface2,
          contentTextStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.text),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          behavior: SnackBarBehavior.floating,
        ),
        chipTheme: ChipThemeData(
          labelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          side: const BorderSide(color: AppColors.border),
          backgroundColor: AppColors.surface2,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? AppColors.green : AppColors.text3),
          trackColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? AppColors.green.withOpacity(0.3) : AppColors.surface2),
        ),
      );
}
