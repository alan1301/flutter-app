import 'package:flutter/material.dart';

/// 5-star luxury color palette & design tokens derived from `project_fe/src/index.css`.
abstract final class AppColors {
  // Navy surfaces
  static const Color navyDark = Color(0xFF0A0F1D);
  static const Color navyCard = Color(0xFF131B2E);
  static const Color navySidebar = Color(0xFF0E1626);
  static const Color navyAccent = Color(0xFF1E293B);

  // Gold accents
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFF6E6B4);
  static const Color goldDark = Color(0xFFB38E22);
  static const Color goldDeep = Color(0xFFAA8214);
  static const Color goldGlow = Color(0x47D4AF37);
  static const Color textOnGold = Color(0xFF0B111E);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldPrimary, goldLight, goldDeep],
    stops: [0.0, 0.5, 1.0],
  );

  // Light surfaces & typography
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color textMain = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color borderColor = Color(0xFFE2E8F0);

  // Semantic status colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color successDark = Color(0xFF065F46);
  static const Color verifiedDark = Color(0xFF047857);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color warningDark = Color(0xFF92400E);

  static const Color danger = Color(0xFFEF4444);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color dangerDark = Color(0xFF991B1B);

  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);
  static const Color infoDark = Color(0xFF1E40AF);

  static const Color purple = Color(0xFF8B5CF6);
  static const Color purpleLight = Color(0xFFEDE9FE);
  static const Color purpleDark = Color(0xFF6D28D9);

  // Action variants
  static const Color blueAction = Color(0xFF2563EB);
  static const Color emeraldAction = Color(0xFF059669);

  // Border radii
  static const double radiusMd = 12.0;
  static const double radiusLg = 20.0;
  static const double radiusFull = 9999.0;

  /// Parses `#RRGGBB`, `#RGB`, or `RRGGBB` hex strings into a [Color] with [fallback].
  static Color parseHexColor(
    String? hex, {
    Color fallback = const Color(0xFF64748B),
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
