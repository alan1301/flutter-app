import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/language_switcher.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/screens/profile_screen.dart';

/// Persistent 3-tab Customer Shell (`Khám phá`, `Đơn của tôi`, `Tài khoản`).
class CustomerShellScreen extends StatelessWidget {
  const CustomerShellScreen({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.hairline, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.onSurfaceSubtle,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          type: BottomNavigationBarType.fixed,
          elevation: 8,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.explore_outlined),
              activeIcon: const Icon(Icons.explore_rounded),
              label: context.tr('Khám phá', 'Explore'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.calendar_month_outlined),
              activeIcon: const Icon(Icons.calendar_month_rounded),
              label: context.tr('Đơn của tôi', 'My Bookings'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline_rounded),
              activeIcon: const Icon(Icons.person_rounded),
              label: context.tr('Tài khoản', 'Account'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Customer "Tài khoản" tab switching cleanly between Guest onboarding and [ProfileScreen].
class AccountTabScreen extends ConsumerWidget {
  const AccountTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    if (authState.isAuthenticated) {
      return const ProfileScreen(embeddedInShell: true);
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(context.tr('TÀI KHOẢN KHÁCH HÀNG', 'GUEST ACCOUNT')),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(
              child: LanguageSwitcher(dense: true),
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('Thành Viên Grand Hotel', 'Grand Hotel Membership'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: AppColors.navyDark),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Đăng nhập hoặc đăng ký kèm CCCD để đồng bộ hồ sơ cá nhân và tận hưởng đặc quyền đặt phòng 5 sao.',
                      'Sign in or register with your ID to sync your profile and enjoy 5-star booking privileges.',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  LuxuryButton(
                    key: const Key('account_guest_login_btn'),
                    label: context.tr('Đăng Nhập', 'Sign In'),
                    icon: Icons.login_rounded,
                    variant: LuxuryButtonVariant.gold,
                    fullWidth: true,
                    onPressed: () => context.push(AppRoutes.login),
                  ),
                  const SizedBox(height: 10),
                  LuxuryButton(
                    key: const Key('account_guest_register_btn'),
                    label: context.tr('Đăng Ký Tài Khoản Mới', 'Create Account'),
                    icon: Icons.person_add_alt_1_rounded,
                    variant: LuxuryButtonVariant.outlineGold,
                    fullWidth: true,
                    onPressed: () => context.push(AppRoutes.register),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
