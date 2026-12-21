import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';

/// Guest onboarding screen displayed on "Đơn của tôi" when unauthenticated.
class MyBookingsGuestEmptyState extends StatelessWidget {
  const MyBookingsGuestEmptyState({
    required this.onLoginPressed,
    super.key,
  });

  final VoidCallback onLoginPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('ĐƠN ĐẶT PHÒNG CỦA TÔI')),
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
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryBorder,
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Đăng Nhập Để Xem Đơn',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Quý khách cần đăng nhập tài khoản thành viên để theo dõi đơn đặt phòng, kiểm tra trạng thái duyệt cọc VietQR và quản lý nhận phòng.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 22),
                  LuxuryButton(
                    key: const Key('my_bookings_guest_login_btn'),
                    label: 'Đăng Nhập Ngay',
                    icon: Icons.login_rounded,
                    variant: LuxuryButtonVariant.gold,
                    fullWidth: true,
                    onPressed: onLoginPressed,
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

/// Error retry card shown when fetching bookings fails and no cached items exist.
class MyBookingsErrorCard extends StatelessWidget {
  const MyBookingsErrorCard({
    required this.errorMessage,
    required this.onRetry,
    super.key,
  });

  final String errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 38,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Không thể tải danh sách đơn',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            LuxuryButton(
              key: const Key('my_bookings_retry_btn'),
              label: 'Thử lại',
              icon: Icons.refresh_rounded,
              variant: LuxuryButtonVariant.gold,
              isSmall: true,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state card shown when the authenticated customer has zero bookings.
class MyBookingsNoBookingsCard extends StatelessWidget {
  const MyBookingsNoBookingsCard({
    required this.onExplorePressed,
    super.key,
  });

  final VoidCallback onExplorePressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hotel_rounded,
                size: 28,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Quý khách chưa có đơn đặt phòng nào',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Hãy khám phá bộ sưu tập phòng nghỉ 5 sao và đặt kỳ nghỉ đầu tiên ngay hôm nay.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            LuxuryButton(
              key: const Key('my_bookings_explore_btn'),
              label: 'Khám Phá Phòng Ngay',
              icon: Icons.explore_rounded,
              variant: LuxuryButtonVariant.gold,
              isSmall: true,
              onPressed: onExplorePressed,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state card shown when active status filter or search query matches zero bookings.
class MyBookingsNoFilterMatchCard extends StatelessWidget {
  const MyBookingsNoFilterMatchCard({
    required this.onResetFilters,
    super.key,
  });

  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.filter_alt_off_rounded,
              size: 36,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Không có đơn ở trạng thái này',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.onSurface,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Chọn bộ lọc "Tất cả" để xem toàn bộ lịch sử đặt phòng của quý khách.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            LuxuryButton(
              key: const Key('my_bookings_reset_filter_btn'),
              label: 'Xem tất cả đơn',
              icon: Icons.restart_alt_rounded,
              variant: LuxuryButtonVariant.outlineGold,
              isSmall: true,
              onPressed: onResetFilters,
            ),
          ],
        ),
      ),
    );
  }
}
