import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

export 'app_colors.dart';
export 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static const double radiusSm = 14;
  static const double radiusMd = 18;
  static const double radiusLg = 22;
  static const double radiusXl = 26;
  static const double radiusPill = 999;

  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(20, 16, 20, 110);

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF153F32).withValues(alpha: 0.045),
          blurRadius: 24,
          spreadRadius: 0,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get glassShadow => [
        BoxShadow(
          color: const Color(0xFF153F32).withValues(alpha: 0.065),
          blurRadius: 30,
          spreadRadius: -2,
          offset: const Offset(0, 12),
        ),
      ];

  static List<BoxShadow> get floatingNavShadow => [
        BoxShadow(
          color: const Color(0xFF153F32).withValues(alpha: 0.11),
          blurRadius: 32,
          spreadRadius: -4,
          offset: const Offset(0, 14),
        ),
      ];
}

class WellnessScrollBehavior extends MaterialScrollBehavior {
  const WellnessScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }
}

class _SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutQuart,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.028),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

ThemeData buildAppTheme({bool isDarkMode = false}) {
  const transitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _SmoothPageTransitionsBuilder(),
      TargetPlatform.iOS: _SmoothPageTransitionsBuilder(),
      TargetPlatform.windows: _SmoothPageTransitionsBuilder(),
      TargetPlatform.macOS: _SmoothPageTransitionsBuilder(),
      TargetPlatform.linux: _SmoothPageTransitionsBuilder(),
    },
  );

  final bgColor = isDarkMode ? const Color(0xFF0F1714) : AppColors.background;
  final surfaceColor = isDarkMode ? const Color(0xFF16221D) : AppColors.surface;
  final textColor = isDarkMode ? const Color(0xFFECFDF5) : AppColors.textPrimary;
  final borderColor = isDarkMode ? const Color(0xFF23382F) : AppColors.border;

  final baseTheme = ThemeData(
    useMaterial3: true,
    brightness: isDarkMode ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: bgColor,
    pageTransitionsTheme: transitions,
    colorScheme: ColorScheme.fromSeed(
      brightness: isDarkMode ? Brightness.dark : Brightness.light,
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.accentGold,
      surface: surfaceColor,
    ),
  );

  final textTheme = GoogleFonts.plusJakartaSansTextTheme(baseTheme.textTheme)
      .apply(
    bodyColor: textColor,
    displayColor: textColor,
  );

  return baseTheme.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: textColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        textStyle: AppTextStyles.h1.copyWith(color: textColor),
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        side: BorderSide(color: borderColor),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: borderColor,
      thickness: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
      hintStyle: AppTextStyles.bodyMuted,
      labelStyle: AppTextStyles.caption,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
  );
}
