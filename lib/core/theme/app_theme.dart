import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'app_colors.dart';

export 'app_colors.dart';

/// Centralized application theme and color system.
/// All colors are centralized in [AppColors] and mapped here for complete consistency.
class AppTheme {
  AppTheme._();

  // =========================================================================
  // CENTRALIZED BRAND COLORS (Direct aliases to AppColors)
  // =========================================================================
  static const Color primary = AppColors.primary;
  static const Color primaryOrange = AppColors.primary;
  static const Color primaryDark = AppColors.primaryDark;
  static const Color terracotta = AppColors.terracotta;
  static const Color terracottaDark = AppColors.terracottaDark;
  static const Color brandBrown = AppColors.brandBrown;
  static const Color roseGold = AppColors.roseGold;
  static const Color sageTeal = AppColors.sageTeal;
  static const Color secondary = AppColors.info;

  // Backgrounds & Surfaces
  static const Color bglight = AppColors.cream;
  static const Color bgDark = AppColors.bgDark;
  static const Color bgNav = AppColors.bgNav;
  static const Color surfaceDark = AppColors.surfaceDark;
  static const Color cardDark = AppColors.cardSurface;
  static const Color cardLight = AppColors.cardSurface;

  // Borders
  static const Color border = AppColors.border;
  static const Color borderLight = AppColors.borderLight;
  static const Color borderDark = AppColors.borderWarm;

  // Typography
  static const Color textLight = AppColors.textLight;
  static const Color textPrimary = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color textMuted = AppColors.textMuted;
  static const Color textDark = AppColors.textDark;

  // Accents & Badges
  static const Color accentGreen = AppColors.success;
  static const Color accentAmber = AppColors.amberLight;
  static const Color accentPurple = AppColors.accentPurple;
  static const Color accentRoseGold = AppColors.accentRoseGold;
  static const Color accentPeach = AppColors.accentPeach;

  // Status & Feedback
  static const Color success = AppColors.success;
  static const Color successBg = AppColors.successBg;
  static const Color error = AppColors.error;
  static const Color errorBg = AppColors.errorBg;

  // =========================================================================
  // TYPOGRAPHY FAMILIES
  // =========================================================================
  static const String fontBody = 'Inter';
  static const String fontDisplay = 'Fraunces';
  static const String fontLanding = 'Nunito Sans';
  static const String fontScript = 'Caveat';

  // =========================================================================
  // THEME DATA CONFIGURATION
  // =========================================================================
  static ThemeData get lightTheme => artisanTheme;
  static ThemeData get darkTheme => artisanTheme;

  static ThemeData get artisanTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.cream,
      primaryColor: AppColors.primary,
      dividerColor: AppColors.divider,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.terracottaDark,
        surface: AppColors.cardSurface,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
        onError: AppColors.white,
      ),
      fontFamily: fontBody,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontDisplay,
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.border, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textLight,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBg,
        hintStyle: const TextStyle(color: AppColors.textPlaceholder, fontSize: 13),
        labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.terracottaDark,
        contentTextStyle: const TextStyle(
          fontFamily: fontBody,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.badgeBorder, width: 0.9),
        ),
      ),
    );
  }
}
