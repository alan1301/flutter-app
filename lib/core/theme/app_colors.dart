import 'package:flutter/material.dart';

/// Architectural Light Luxury color palette & design tokens matching `project_fe/DESIGN.md`.
abstract final class AppColors {
  // Brand Emerald Accent (`DESIGN.md`)
  static const Color primary = Color(0xFF0F5132);
  static const Color primaryHover = Color(0xFF0B3D26);
  static const Color primarySoft = Color(0xFFECFDF5);
  static const Color primaryBorder = Color(0xFFA7F3D0);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Cool-Neutral Surfaces & Typography (`DESIGN.md`)
  static const Color canvas = Color(0xFFF8F9FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceRecessed = Color(0xFFF1F3F5);
  static const Color onSurface = Color(0xFF18181B);
  static const Color onSurfaceMuted = Color(0xFF52525B);
  static const Color onSurfaceSubtle = Color(0xFF71717A);
  static const Color hairline = Color(0xFFE4E4E7);

  // Semantic Status Pill Tokens (`DESIGN.md` / `StatusPill.jsx`)
  static const Color statusAvailableBg = Color(0xFFDCFCE7);
  static const Color statusAvailableText = Color(0xFF166534);
  static const Color statusAvailableDot = Color(0xFF16A34A);

  static const Color statusOccupiedBg = Color(0xFFFEE2E2);
  static const Color statusOccupiedText = Color(0xFF991B1B);
  static const Color statusOccupiedDot = Color(0xFFDC2626);

  static const Color statusPendingBg = Color(0xFFFEF3C7);
  static const Color statusPendingText = Color(0xFF92400E);
  static const Color statusPendingDot = Color(0xFFD97706);

  static const Color statusInfoBg = Color(0xFFE0F2FE);
  static const Color statusInfoText = Color(0xFF1E3A5F);
  static const Color statusInfoDot = Color(0xFF0284C7);

  static const Color statusNeutralBg = Color(0xFFF1F3F5);
  static const Color statusNeutralText = Color(0xFF52525B);
  static const Color statusNeutralDot = Color(0xFF71717A);

  // Shape Consistency Lock
  static const double radiusControl = 10.0;
  static const double radiusCard = 16.0;
  static const double radiusFull = 9999.0;

  // Legacy token aliases preserved for compatibility across existing screens
  static const Color navyDark = onSurface;
  static const Color navyCard = Color(0xFF27272A);
  static const Color navySidebar = onSurface;
  static const Color navyAccent = Color(0xFF3F3F46);

  static const Color goldPrimary = primary;
  static const Color goldLight = primarySoft;
  static const Color goldDark = primaryHover;
  static const Color goldDeep = primaryHover;
  static const Color goldGlow = Color(0x2E0F5132);
  static const Color textOnGold = onPrimary;

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryHover],
  );

  static const Color backgroundLight = canvas;
  static const Color surfaceWhite = surface;
  static const Color textMain = onSurface;
  static const Color textSecondary = onSurfaceMuted;
  static const Color textMuted = onSurfaceSubtle;
  static const Color borderColor = hairline;

  // Semantic status aliases
  static const Color success = statusAvailableDot;
  static const Color successLight = statusAvailableBg;
  static const Color successDark = statusAvailableText;
  static const Color verifiedDark = primary;

  static const Color warning = statusPendingDot;
  static const Color warningLight = statusPendingBg;
  static const Color warningDark = statusPendingText;

  static const Color danger = statusOccupiedDot;
  static const Color dangerLight = statusOccupiedBg;
  static const Color dangerDark = statusOccupiedText;

  static const Color info = statusInfoDot;
  static const Color infoLight = statusInfoBg;
  static const Color infoDark = statusInfoText;

  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleLight = Color(0xFFEDE9FE);
  static const Color purpleDark = Color(0xFF5B21B6);

  // Action variants
  static const Color blueAction = Color(0xFF0284C7);
  static const Color emeraldAction = primary;

  static const double radiusMd = radiusControl;
  static const double radiusLg = radiusCard;

  /// Parses `#RRGGBB`, `#RGB`, or `RRGGBB` hex strings into a [Color] with [fallback].
  static Color parseHexColor(
    String? hex, {
    Color fallback = const Color(0xFF52525B),
  }) {
    if (hex == null) return fallback;
    var cleaned = hex.trim();
    if (cleaned.isEmpty) return fallback;
    if (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1);
    } else if (cleaned.toLowerCase().startsWith('0x')) {
      cleaned = cleaned.substring(2);
    }
    if (cleaned.length == 3) {
      cleaned = cleaned.split('').map((c) => '$c$c').join();
    }
    if (cleaned.length == 6) {
      cleaned = 'FF$cleaned';
    }
    if (cleaned.length != 8) return fallback;
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed);
  }
}
