import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Active theme flag synced with [HealthState.isDarkMode] and [MaterialApp].
  static bool isDark = false;

  // Core Surfaces & Backgrounds (Premium Wellness Palette)
  static Color backgroundFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF0F1714) : const Color(0xFFF5F8F6);
  static Color surfaceFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF16221D) : const Color(0xFFFFFFFF);
  static Color surfaceMutedFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF1E2D27) : const Color(0xFFECF2EE);
  static Color borderFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF263B32) : const Color(0xFFE0E9E3);

  static Color textPrimaryFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFFECFDF5) : const Color(0xFF1C2923);
  static Color textSecondaryFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFFA3B8AE) : const Color(0xFF89938D);
  static Color textMutedFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF788E84) : const Color(0xFF9EA7A2);

  static Color primarySoftFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF1A352A) : const Color(0xFFE5F2EB);
  static Color primaryPillFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF224A3A) : const Color(0xFFD5E9DE);
  static Color primaryTextFrom(bool isDarkMode) =>
      isDarkMode ? const Color(0xFF6EE7B7) : const Color(0xFF153F32);

  // Adaptive Surface & Background Getters
  static Color get background => backgroundFrom(isDark);
  static Color get surface => surfaceFrom(isDark);
  static Color get surfaceMuted => surfaceMutedFrom(isDark);
  static Color get border => borderFrom(isDark);

  // Selective Glassmorphism Tokens
  static Color get glassWhite => isDark
      ? const Color.fromRGBO(22, 34, 29, 0.78)
      : const Color.fromRGBO(255, 255, 255, 0.65);
  static Color get glassWhiteStrong => isDark
      ? const Color.fromRGBO(22, 34, 29, 0.90)
      : const Color.fromRGBO(255, 255, 255, 0.78);
  static Color get glassBorder => isDark
      ? const Color.fromRGBO(58, 102, 82, 0.48)
      : const Color.fromRGBO(255, 255, 255, 0.88);
  static const Color glassDark = Color.fromRGBO(21, 63, 50, 0.72);
  static const Color glassDarkBorder = Color.fromRGBO(255, 255, 255, 0.22);

  // Adaptive Typography Colors
  static Color get textPrimary => textPrimaryFrom(isDark);
  static Color get textSecondary => textSecondaryFrom(isDark);
  static Color get textMuted => textMutedFrom(isDark);

  // Brand Forest Greens & Soft Mint
  static const Color primary = Color(0xFF205C46);
  static const Color primaryDark = Color(0xFF153F32);
  static Color get primarySoft => primarySoftFrom(isDark);
  static Color get primaryPill => primaryPillFrom(isDark);
  static Color get primaryText => primaryTextFrom(isDark);

  // Warm Gold / Amber Wellness Accent (#D9A45B)
  static const Color accentGold = Color(0xFFD9A45B);
  static Color get accentGoldDark =>
      isDark ? const Color(0xFFF0C475) : const Color(0xFF9E6E2A);
  static Color get accentGoldSoft =>
      isDark ? const Color(0xFF2E2618) : const Color(0xFFFAF3E6);

  // Calorie & Energy Tokens mapped to Warm Accent (#D9A45B)
  static const Color calorie = accentGold;
  static Color get calorieDark => accentGoldDark;
  static Color get calorieSoft => accentGoldSoft;
  static const Color warning = accentGold;
  static Color get warningDark => accentGoldDark;
  static Color get warningSoft => accentGoldSoft;

  // Favorite Rose Accent (used sparingly for heart icon)
  static const Color accent = Color(0xFFD95B7A);
  static const Color accentDark = Color(0xFFB0405C);
  static Color get accentSoft =>
      isDark ? const Color(0xFF331B23) : const Color(0xFFFDF0F3);

  // Hydration & Sleep Semantic Tones (muted & harmonious)
  static const Color hydration = Color(0xFF3A82B5);
  static Color get hydrationSoft =>
      isDark ? const Color(0xFF162A38) : const Color(0xFFEAF3FA);

  static const Color sleep = Color(0xFF635B9E);
  static Color get sleepSoft =>
      isDark ? const Color(0xFF221F36) : const Color(0xFFF0EFF8);

  // Semantic Error
  static const Color error = Color(0xFFD1495B);
  static Color get errorSoft =>
      isDark ? const Color(0xFF36191E) : const Color(0xFFFDEEEF);
}
