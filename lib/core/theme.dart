import 'package:flutter/material.dart';

/// Visual language: clean, light, high-contrast with a single violet accent
/// (inspired by modern productivity apps on Mobbin).
class AppColors {
  static const bg = Color(0xFFF6F5FB);
  static const surface = Colors.white;
  static const ink = Color(0xFF14121F);
  static const muted = Color(0xFF6E6A85);
  static const line = Color(0xFFE6E3F0);
  static const accent = Color(0xFF5B3DF5);
  static const accentSoft = Color(0xFFEDE8FF);
  static const success = Color(0xFF17B26A);
  static const danger = Color(0xFFE5484D);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.surface,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.line)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.line)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.accent, width: 2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.danger)),
      labelStyle: const TextStyle(color: AppColors.muted),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class AppText {
  static const title = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.15);
  static const subtitle = TextStyle(fontSize: 15, color: AppColors.muted, height: 1.45);
  static const label = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: AppColors.muted);
}
