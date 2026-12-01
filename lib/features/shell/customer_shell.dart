import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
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
            top: BorderSide(color: AppColors.borderColor, width: 1),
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
          backgroundColor: AppColors.surfaceWhite,
          selectedItemColor: AppColors.goldDark,
          unselectedItemColor: AppColors.textMuted,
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
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore_rounded),
              label: 'Khám phá',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month_rounded),
              label: 'Đơn của tôi',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Tài khoản',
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
      appBar: AppBar(title: const Text('TÀI KHOẢN KHÁCH HÀNG')),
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
                      color: AppColors.navyDark,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.goldPrimary.withValues(alpha: 0.6),
                      ),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.goldPrimary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Thành Viên Grand Hotel',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: AppColors.navyDark),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Đăng nhập hoặc đăng ký kèm CCCD để đồng bộ hồ sơ cá nhân và tận hưởng đặc quyền đặt phòng 5 sao.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  LuxuryButton(
                    key: const Key('account_guest_login_btn'),
                    label: 'Đăng Nhập',
                    icon: Icons.login_rounded,
                    variant: LuxuryButtonVariant.gold,
                    fullWidth: true,
                    onPressed: () => context.push(AppRoutes.login),
                  ),
                  const SizedBox(height: 10),
                  LuxuryButton(
                    key: const Key('account_guest_register_btn'),
                    label: 'Đăng Ký Tài Khoản Mới',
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
