import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';

/// Luxury splash screen shown while `AuthNotifier.initialize()` checks JWT & `/auth/me`.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDark,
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
                    color: AppColors.navyCard,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.goldPrimary.withValues(alpha: 0.65),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.goldGlow,
                        blurRadius: 28,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const FaIcon(
                    FontAwesomeIcons.crown,
                    color: AppColors.goldPrimary,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'GRAND HOTEL & RESORTS',
                  textAlign: TextAlign.center,
                  style: AppTheme.goldTitleStyle(
                    fontSize: 22,
                    letterSpacing: 2.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '5-STAR LUXURY EXPERIENCE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3.0,
                  ),
                ),
                const SizedBox(height: 36),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.goldPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Đang khởi tạo phiên làm việc...',
                  style: TextStyle(
                    color: Colors.white70,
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
