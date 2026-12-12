import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Core Surfaces & Backgrounds (Premium Wellness Palette)
  static const Color background = Color(0xFFF5F8F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFECF2EE);
  static const Color border = Color(0xFFE0E9E3);

  // Selective Glassmorphism Tokens
  static const Color glassWhite = Color.fromRGBO(255, 255, 255, 0.65);
  static const Color glassWhiteStrong = Color.fromRGBO(255, 255, 255, 0.78);
  static const Color glassBorder = Color.fromRGBO(255, 255, 255, 0.88);
  static const Color glassDark = Color.fromRGBO(21, 63, 50, 0.72);
  static const Color glassDarkBorder = Color.fromRGBO(255, 255, 255, 0.22);

  // Typography Colors
  static const Color textPrimary = Color(0xFF1C2923);
  static const Color textSecondary = Color(0xFF89938D);
  static const Color textMuted = Color(0xFF9EA7A2);

  // Brand Forest Greens & Soft Mint
  static const Color primary = Color(0xFF205C46);
  static const Color primaryDark = Color(0xFF153F32);
  static const Color primarySoft = Color(0xFFE5F2EB);
  static const Color primaryPill = Color(0xFFD5E9DE);

  // Warm Gold / Amber Wellness Accent (#D9A45B)
  static const Color accentGold = Color(0xFFD9A45B);
  static const Color accentGoldDark = Color(0xFF9E6E2A);
  static const Color accentGoldSoft = Color(0xFFFAF3E6);

  // Calorie & Energy Tokens mapped to Warm Accent (#D9A45B)
  static const Color calorie = accentGold;
  static const Color calorieDark = accentGoldDark;
  static const Color calorieSoft = accentGoldSoft;
  static const Color warning = accentGold;
  static const Color warningDark = accentGoldDark;
  static const Color warningSoft = accentGoldSoft;

  // Favorite Rose Accent (used sparingly for heart icon)
  static const Color accent = Color(0xFFD95B7A);
  static const Color accentDark = Color(0xFFB0405C);
  static const Color accentSoft = Color(0xFFFDF0F3);

  // Hydration & Sleep Semantic Tones (muted & harmonious)
  static const Color hydration = Color(0xFF3A82B5);
  static const Color hydrationSoft = Color(0xFFEAF3FA);

  static const Color sleep = Color(0xFF635B9E);
  static const Color sleepSoft = Color(0xFFF0EFF8);

  // Semantic Error
  static const Color error = Color(0xFFD1495B);
  static const Color errorSoft = Color(0xFFFDEEEF);
}
