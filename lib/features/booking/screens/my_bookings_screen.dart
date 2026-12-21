import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_card.dart';
import 'package:hotel_mobile_app/features/booking/widgets/my_bookings_empty_states.dart';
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
        title: Text(
          context.tr('Xác nhận hủy giữ chỗ', 'Confirm hold cancellation'),
        ),
        content: Text(
          context.tr(
            'Quý khách có chắc chắn muốn hủy giữ chỗ đơn ${booking.id} (Phòng ${booking.roomId})?',
            'Are you sure you want to cancel the hold for ${booking.id} (Room ${booking.roomId})?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(context.tr('Giữ lại', 'Keep hold')),
          ),
          FilledButton(
            key: const Key('confirm_cancel_hold_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusOccupiedText,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(context.tr('Hủy giữ chỗ', 'Cancel hold')),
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
        context.tr(
          'Đã hủy giữ chỗ đơn ${booking.id}.',
          'Cancelled hold for booking ${booking.id}.',
        ),
        title: context.tr('Đã hủy giữ chỗ', 'Hold cancelled'),
      );
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          context.tr(
            'Không thể hủy giữ chỗ lúc này.',
            'Unable to cancel hold right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Thao tác thất bại', 'Action failed'),
      );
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
      return MyBookingsGuestEmptyState(
        onLoginPressed: () => context.push(AppRoutes.login),
      );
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
      appBar: AppBar(
        title: Text(context.tr('ĐƠN ĐẶT PHÒNG CỦA TÔI', 'MY BOOKINGS')),
      ),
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
                          context.tr('QUẢN LÝ LƯU TRÚ', 'STAY MANAGEMENT'),
                          style: AppTheme.monoStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                        if (bookingsState.hasLoaded)
                          Text(
                            context.tr(
                              '${filteredBookings.length} đơn',
                              '${filteredBookings.length} bookings',
                            ),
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
                      context.tr('Lịch Sử Đặt Phòng', 'Booking History'),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.onSurface,
                                fontSize: 22,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(
                        'Theo dõi giữ chỗ VietQR, xác nhận cọc và trạng thái nhận phòng của ${authState.user!.displayName}.',
                        'Track VietQR holds, deposit confirmations, and check-in status for ${authState.user!.displayName}.',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('my_bookings_search_field'),
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: context.tr(
                          'Tìm theo mã đơn BK-..., số hoặc tên phòng...',
                          'Search by booking ID BK-..., room number, or name...',
                        ),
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
      label: Text(
        context.isEn
            ? DomainL10n.status(chip.label, isEn: true)
            : chip.label,
      ),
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
            child: MyBookingsErrorCard(
              errorMessage: bookingsState.errorMessage!,
              onRetry: () => ref
                  .read(bookingsProvider.notifier)
                  .loadBookings(force: true),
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
            child: MyBookingsNoBookingsCard(
              onExplorePressed: () => context.go(AppRoutes.explore),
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
            child: MyBookingsNoFilterMatchCard(
              onResetFilters: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
                ref.read(bookingsProvider.notifier).resetFilter();
              },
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
