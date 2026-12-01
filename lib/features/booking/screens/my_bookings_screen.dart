import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_card.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Customer "Đơn của tôi" tab showing Guest onboarding CTA or authenticated booking history
/// with status filter chips, Pull-to-Refresh, and Shimmer loading states.
class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen> {
  static const List<({String value, String label, String keySuffix})>
      _filterChips = [
    (value: BookingFilterStatus.all, label: 'Tất cả', keySuffix: 'ALL'),
    (
      value: BookingFilterStatus.pendingCheckIn,
      label: 'Chờ check-in',
      keySuffix: 'pending',
    ),
    (
      value: BookingFilterStatus.checkedIn,
      label: 'Đã check-in',
      keySuffix: 'checked_in',
    ),
    (
      value: BookingFilterStatus.completed,
      label: 'Đã hoàn thành',
      keySuffix: 'completed',
    ),
    (
      value: BookingFilterStatus.cancelled,
      label: 'Đã hủy',
      keySuffix: 'cancelled',
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted && ref.read(authProvider).isAuthenticated) {
        ref.read(bookingsProvider.notifier).loadBookings();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      final switchedIntoAuth = next.isAuthenticated &&
          (previous?.isAuthenticated != true ||
              previous?.user?.id != next.user?.id);
      if (switchedIntoAuth) {
        ref.read(bookingsProvider.notifier).loadBookings(force: true);
      }
    });

    final authState = ref.watch(authProvider);
    if (!authState.isAuthenticated) {
      return _buildGuestEmptyState(context);
    }

    final bookingsState = ref.watch(bookingsProvider);
    final myBookings = ref.watch(myBookingsProvider);
    final filteredBookings = ref.watch(filteredMyBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(title: const Text('ĐƠN ĐẶT PHÒNG CỦA TÔI')),
      body: RefreshIndicator(
        color: AppColors.goldDark,
        backgroundColor: AppColors.surfaceWhite,
        onRefresh: () => ref.read(bookingsProvider.notifier).refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'QUẢN LÝ LƯU TRÚ',
                          style: TextStyle(
                            color: AppColors.goldDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                        if (bookingsState.hasLoaded)
                          Text(
                            '${filteredBookings.length} đơn',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Lịch Sử Đặt Phòng',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.navyDark,
                                fontSize: 22,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Theo dõi xác nhận cọc VietQR và trạng thái nhận phòng của ${authState.user!.displayName}.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _filterChips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final chip = _filterChips[index];
                    final isSelected =
                        bookingsState.selectedStatusFilter == chip.value;
                    return ChoiceChip(
                      key: Key('my_bookings_chip_${chip.keySuffix}'),
                      label: Text(chip.label),
                      selected: isSelected,
                      onSelected: (_) => ref
                          .read(bookingsProvider.notifier)
                          .setStatusFilter(chip.value),
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.surfaceWhite,
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.goldPrimary
                            : AppColors.borderColor,
                        width: isSelected ? 1.5 : 1,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? AppColors.goldLight
                            : AppColors.textMain,
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                      showCheckmark: false,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusFull),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ..._buildContentSlivers(
              context: context,
              bookingsState: bookingsState,
              myBookings: myBookings,
              filteredBookings: filteredBookings,
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestEmptyState(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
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
                      color: AppColors.navyDark,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.goldPrimary.withValues(alpha: 0.65),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.goldPrimary,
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
                        ?.copyWith(color: AppColors.navyDark),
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
                    onPressed: () => context.push(AppRoutes.login),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContentSlivers({
    required BuildContext context,
    required BookingsState bookingsState,
    required List<BookingModel> myBookings,
    required List<BookingModel> filteredBookings,
  }) {
    if (bookingsState.isLoading && !bookingsState.hasLoaded) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, _) => const BookingShimmerCard(),
          ),
        ),
      ];
    }

    if (bookingsState.errorMessage != null && myBookings.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 38,
                      color: AppColors.goldDark,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Không thể tải danh sách đơn',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.navyDark,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bookingsState.errorMessage!,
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
                      onPressed: () => ref
                          .read(bookingsProvider.notifier)
                          .loadBookings(force: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ];
    }

    if (myBookings.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.navyDark.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.hotel_rounded,
                        size: 28,
                        color: AppColors.goldDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Quý khách chưa có đơn đặt phòng nào',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.navyDark,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Hãy khám phá bộ sưu tập phòng nghỉ 5 sao và đặt kỳ nghỉ đầu tiên ngay hôm nay.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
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
                      onPressed: () => context.go(AppRoutes.explore),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ];
    }

    if (filteredBookings.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.filter_alt_off_rounded,
                      size: 36,
                      color: AppColors.goldDark,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Không có đơn ở trạng thái này',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.navyDark,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Chọn bộ lọc "Tất cả" để xem toàn bộ lịch sử đặt phòng của quý khách.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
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
                      onPressed: () =>
                          ref.read(bookingsProvider.notifier).resetFilter(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverList.separated(
          itemCount: filteredBookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final booking = filteredBookings[index];
            return BookingCard(
              booking: booking,
              onTap: () => context.push(
                AppRoutes.bookingDetailPath(booking.id),
                extra: booking,
              ),
            );
          },
        ),
      ),
    ];
  }
}
