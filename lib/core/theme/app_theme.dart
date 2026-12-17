import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Application theme configuration using Be Vietnam Pro & JetBrains Mono
/// matching the Architectural Light Luxury system in `project_fe/DESIGN.md`.
abstract final class AppTheme {
  /// Clean editorial title style used across headers and brand marks.
  static TextStyle goldTitleStyle({
    double fontSize = 18,
    Color color = AppColors.onSurface,
    double letterSpacing = -0.3,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return GoogleFonts.beVietnamPro(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  /// Monospace style with tabular numerals for prices, IDs, dates, and KPIs.
  static TextStyle monoStyle({
    double fontSize = 13,
    Color color = AppColors.onSurface,
    FontWeight fontWeight = FontWeight.w500,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      decoration: decoration,
    ).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextTheme _buildTextTheme(TextTheme base, {required bool isDark}) {
    final primaryColor = isDark ? Colors.white : AppColors.onSurface;
    final secondaryColor =
        isDark ? AppColors.onSurfaceSubtle : AppColors.onSurfaceMuted;

    TextStyle sans(
      TextStyle? style, {
      Color? color,
      FontWeight? weight,
      double? height,
      double? letterSpacing,
    }) {
      return GoogleFonts.beVietnamPro(
        textStyle: style,
        color: color ?? primaryColor,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      );
    }

    return TextTheme(
      displayLarge: sans(base.displayLarge,
          weight: FontWeight.w600, letterSpacing: -1.0, height: 1.12),
      displayMedium: sans(base.displayMedium,
          weight: FontWeight.w600, letterSpacing: -0.8, height: 1.15),
      displaySmall: sans(base.displaySmall,
          weight: FontWeight.w600, letterSpacing: -0.6, height: 1.18),
      headlineLarge: sans(base.headlineLarge,
          weight: FontWeight.w600, letterSpacing: -0.5, height: 1.2),
      headlineMedium: sans(base.headlineMedium,
          weight: FontWeight.w600, letterSpacing: -0.4, height: 1.22),
      headlineSmall: sans(base.headlineSmall,
          weight: FontWeight.w600, letterSpacing: -0.3, height: 1.25),
      titleLarge:
          sans(base.titleLarge, weight: FontWeight.w600, letterSpacing: -0.3),
      titleMedium:
          sans(base.titleMedium, weight: FontWeight.w600, letterSpacing: -0.2),
      titleSmall: sans(base.titleSmall, weight: FontWeight.w600),
      bodyLarge: sans(base.bodyLarge, height: 1.5),
      bodyMedium: sans(base.bodyMedium, color: secondaryColor, height: 1.45),
      bodySmall: sans(base.bodySmall, color: AppColors.onSurfaceSubtle),
      labelLarge: sans(base.labelLarge, weight: FontWeight.w600),
      labelMedium:
          sans(base.labelMedium, color: secondaryColor, weight: FontWeight.w500),
      labelSmall:
          sans(base.labelSmall, color: AppColors.onSurfaceSubtle, weight: FontWeight.w500),
    );
  }

  /// Unified Light Architectural theme matching `project_fe/DESIGN.md`.
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _buildTextTheme(base.textTheme, isDark: false);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.onSurface,
        onSecondary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        error: AppColors.danger,
        onError: Colors.white,
        outline: AppColors.hairline,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.onSurface),
        titleTextStyle: goldTitleStyle(fontSize: 17, color: AppColors.onSurface),
        shape: const Border(
          bottom: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusCard),
          side: const BorderSide(color: AppColors.hairline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusCard),
          side: const BorderSide(color: AppColors.hairline),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppColors.radiusCard),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.onSurfaceSubtle, fontSize: 14),
        labelStyle: const TextStyle(
          color: AppColors.onSurfaceMuted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusControl),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.onSurface,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.hairline, width: 1),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusControl),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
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

  /// Dark theme fallback kept for ThemeData compatibility.
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = _buildTextTheme(base.textTheme, isDark: true);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.onSurface,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.primarySoft,
        onSecondary: AppColors.onSurface,
        surface: AppColors.navyCard,
        onSurface: Colors.white,
        error: AppColors.danger,
        onError: Colors.white,
        outline: AppColors.navyAccent,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.onSurface,
        foregroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: goldTitleStyle(fontSize: 17, color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: AppColors.navyCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusCard),
          side: const BorderSide(color: AppColors.navyAccent),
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
