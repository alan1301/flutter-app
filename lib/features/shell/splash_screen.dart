import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';

/// Architectural Light Luxury splash screen shown while `AuthNotifier.initialize()` checks JWT & `/auth/me`.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryBorder,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: BrandLogo(width: 52, height: 42),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'GRAND HOTEL & RESORTS',
                  textAlign: TextAlign.center,
                  style: AppTheme.goldTitleStyle(
                    fontSize: 20,
                    color: AppColors.onSurface,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '5-STAR ARCHITECTURAL HOSPITALITY',
                  textAlign: TextAlign.center,
                  style: AppTheme.monoStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 36),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  context.tr(
                    'Đang khởi tạo phiên làm việc...',
                    'Initializing session...',
                  ),
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
