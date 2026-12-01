import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Application theme configuration using Plus Jakarta Sans, Playfair Display, and Cinzel.
abstract final class AppTheme {
  /// Cinzel display style reserved for luxury brand titles and gold headings.
  static TextStyle goldTitleStyle({
    double fontSize = 20,
    Color color = Colors.white,
    double letterSpacing = 1.5,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    return GoogleFonts.cinzel(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextTheme _buildTextTheme(TextTheme base, {required bool isDark}) {
    final primaryColor = isDark ? Colors.white : AppColors.textMain;
    final secondaryColor = isDark ? AppColors.textMuted : AppColors.textSecondary;

    TextStyle jakarta(TextStyle? style, {Color? color, FontWeight? weight, double? height}) {
      return GoogleFonts.plusJakartaSans(
        textStyle: style,
        color: color ?? primaryColor,
        fontWeight: weight,
        height: height,
      );
    }

    TextStyle playfair(TextStyle? style) {
      return GoogleFonts.playfairDisplay(
        textStyle: style,
        fontWeight: FontWeight.w700,
        color: primaryColor,
      );
    }

    return TextTheme(
      displayLarge: playfair(base.displayLarge),
      displayMedium: playfair(base.displayMedium),
      displaySmall: playfair(base.displaySmall),
      headlineLarge: playfair(base.headlineLarge),
      headlineMedium: playfair(base.headlineMedium),
      headlineSmall: playfair(base.headlineSmall),
      titleLarge: jakarta(base.titleLarge, weight: FontWeight.w700),
      titleMedium: jakarta(base.titleMedium, weight: FontWeight.w600),
      titleSmall: jakarta(base.titleSmall, weight: FontWeight.w600),
      bodyLarge: jakarta(base.bodyLarge, height: 1.5),
      bodyMedium: jakarta(base.bodyMedium, color: secondaryColor, height: 1.5),
      bodySmall: jakarta(base.bodySmall, color: AppColors.textMuted),
      labelLarge: jakarta(base.labelLarge, weight: FontWeight.w600),
      labelMedium: jakarta(base.labelMedium, color: secondaryColor, weight: FontWeight.w600),
      labelSmall: jakarta(base.labelSmall, color: AppColors.textMuted),
    );
  }

  /// Light theme matching the Grand Hotel & Resorts web palette.
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _buildTextTheme(base.textTheme, isDark: false);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: AppColors.goldPrimary,
        onPrimary: AppColors.textOnGold,
        secondary: AppColors.navyDark,
        onSecondary: Colors.white,
        surface: AppColors.surfaceWhite,
        onSurface: AppColors.textMain,
        error: AppColors.danger,
        onError: Colors.white,
        outline: AppColors.borderColor,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.navyDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.goldPrimary),
        titleTextStyle: goldTitleStyle(fontSize: 18),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusLg),
          side: const BorderSide(color: AppColors.borderColor),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusLg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.borderColor, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.borderColor, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.goldPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navyDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.goldDark,
          side: const BorderSide(color: AppColors.goldPrimary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderColor,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }

  /// Dark luxury theme matching the Navy Dark / Navy Card sections.
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = _buildTextTheme(base.textTheme, isDark: true);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.navyDark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.goldPrimary,
        onPrimary: AppColors.textOnGold,
        secondary: AppColors.goldLight,
        onSecondary: AppColors.navyDark,
        surface: AppColors.navyCard,
        onSurface: Colors.white,
        error: AppColors.danger,
        onError: Colors.white,
        outline: AppColors.navyAccent,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.navySidebar,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.goldPrimary),
        titleTextStyle: goldTitleStyle(fontSize: 18),
      ),
      cardTheme: CardThemeData(
        color: AppColors.navyCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusLg),
          side: BorderSide(
            color: AppColors.goldPrimary.withValues(alpha: 0.2),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.navyCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusLg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.navySidebar,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.navyAccent, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.navyAccent, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.goldPrimary, width: 1.5),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}
