import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_card.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Customer "Đơn của tôi" tab showing Guest onboarding CTA or authenticated booking history
/// with all 7 status filter chips, VietQR hold resume/cancel, Pull-to-Refresh, and Shimmer loading.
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
      value: BookingFilterStatus.holding,
      label: 'Đang giữ chỗ',
      keySuffix: 'holding',
    ),
    (
      value: BookingStatus.pendingPaymentVerification,
      label: 'Chờ xác nhận thanh toán',
      keySuffix: 'pending_payment_verification',
    ),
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
      value: BookingFilterStatus.expiredHold,
      label: 'Hết hạn giữ chỗ',
      keySuffix: 'expired',
    ),
    (
      value: BookingFilterStatus.cancelled,
      label: 'Đã hủy',
      keySuffix: 'cancelled',
    ),
  ];

  final _searchController = TextEditingController();
  String _searchQuery = '';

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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resumeQrPayment(BookingModel booking) {
    final roomsState = ref.read(roomsProvider);
    final room = roomsState.findById(booking.roomId) ??
        RoomModel(
          id: booking.roomId,
          name: booking.roomName ?? 'Phòng ${booking.roomId}',
          type: 'Standard',
          price: booking.totalAmount,
        );
    context.push(
      AppRoutes.vietQrPayment,
      extra: PendingVietQrBooking(booking: booking, room: room),
    );
  }

  Future<void> _cancelHeldBooking(BookingModel booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận hủy giữ chỗ'),
        content: Text(
          'Quý khách có chắc chắn muốn hủy giữ chỗ đơn ${booking.id} (Phòng ${booking.roomId})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            key: const Key('confirm_cancel_hold_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusOccupiedText,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Hủy giữ chỗ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final updated = await ref
        .read(bookingsProvider.notifier)
        .cancelHeldBooking(booking.id);
    if (!mounted) return;
    if (updated != null) {
      ToastHelper.info(
        context,
        'Đã hủy giữ chỗ đơn ${booking.id}.',
        title: 'Đã hủy giữ chỗ',
      );
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          'Không thể hủy giữ chỗ lúc này.';
      ToastHelper.error(context, err, title: 'Thao tác thất bại');
    }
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
    final statusFilteredBookings = ref.watch(filteredMyBookingsProvider);
    final q = _searchQuery.trim().toLowerCase();
    final filteredBookings = q.isEmpty
        ? statusFilteredBookings
        : statusFilteredBookings
            .where(
              (b) =>
                  b.id.toLowerCase().contains(q) ||
                  b.roomId.toLowerCase().contains(q) ||
                  (b.roomName?.toLowerCase().contains(q) ?? false),
            )
            .toList(growable: false);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('ĐƠN ĐẶT PHÒNG CỦA TÔI')),
      body: LuxuryRefreshIndicator(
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
                        Text(
                          'QUẢN LÝ LƯU TRÚ',
                          style: AppTheme.monoStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                        if (bookingsState.hasLoaded)
                          Text(
                            '${filteredBookings.length} đơn',
                            style: AppTheme.monoStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceMuted,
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
                                color: AppColors.onSurface,
                                fontSize: 22,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Theo dõi giữ chỗ VietQR, xác nhận cọc và trạng thái nhận phòng của ${authState.user!.displayName}.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('my_bookings_search_field'),
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Tìm theo mã đơn BK-..., số hoặc tên phòng...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColors.onSurfaceMuted,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      for (int i = 0; i < _filterChips.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        _buildFilterChip(
                          _filterChips[i],
                          bookingsState.selectedStatusFilter ==
                              _filterChips[i].value,
                        ),
                      ],
                    ],
                  ),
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

  Widget _buildFilterChip(
    ({String value, String label, String keySuffix}) chip,
    bool isSelected,
  ) {
    return ChoiceChip(
      key: Key('my_bookings_chip_${chip.keySuffix}'),
      label: Text(chip.label),
      selected: isSelected,
      onSelected: (_) =>
          ref.read(bookingsProvider.notifier).setStatusFilter(chip.value),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.hairline,
        width: 1,
      ),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.onSurface,
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusFull),
      ),
    );
  }

  Widget _buildGuestEmptyState(BuildContext context) {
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
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                        ref.read(bookingsProvider.notifier).resetFilter();
                      },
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
              onResumeQrPressed:
                  booking.isHolding ? () => _resumeQrPayment(booking) : null,
              onCancelHoldPressed:
                  booking.isHolding ? () => _cancelHeldBooking(booking) : null,
            );
          },
        ),
      ),
    ];
  }
}
