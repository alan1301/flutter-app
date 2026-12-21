import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/bookings/cccd_viewer_sheet.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Admin Bookings and CCCD Management screen supporting all 6 booking
/// statuses including `Đang giữ chỗ` and `Hết hạn giữ chỗ`.
class AdminBookingsScreen extends ConsumerStatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  ConsumerState<AdminBookingsScreen> createState() =>
      _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends ConsumerState<AdminBookingsScreen> {
  static const List<({String value, String label})> _statusChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: BookingStatus.holding, label: 'Đang giữ chỗ'),
    (value: BookingStatus.pendingCheckIn, label: 'Chờ check-in'),
    (value: BookingStatus.checkedIn, label: 'Đã check-in'),
    (value: BookingStatus.completed, label: 'Đã hoàn thành'),
    (value: BookingStatus.expiredHold, label: 'Hết hạn giữ chỗ'),
    (value: BookingStatus.cancelled, label: 'Đã hủy'),
  ];

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'ALL';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BookingModel> _applyFilters(List<BookingModel> bookings) {
    final q = _searchQuery.trim().toLowerCase();
    return bookings.where((b) {
      final matchesSearch = q.isEmpty ||
          b.id.toLowerCase().contains(q) ||
          b.customerName.toLowerCase().contains(q) ||
          (b.phone?.toLowerCase().contains(q) ?? false) ||
          (b.cccd?.toLowerCase().contains(q) ?? false) ||
          b.roomId.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == 'ALL' || b.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList(growable: false);
  }

  int _countForStatus(List<BookingModel> bookings, String statusValue) {
    if (statusValue == 'ALL') return bookings.length;
    return bookings.where((b) => b.status == statusValue).length;
  }

  void _openWalkInBooking(List<RoomModel> rooms) {
    RoomModel? target;
    for (final r in rooms) {
      if (r.isAvailable) {
        target = r;
        break;
      }
    }
    target ??= rooms.isNotEmpty ? rooms.first : null;

    if (target == null) {
      ToastHelper.error(
        context,
        'Hiện chưa có phòng khả dụng để nhận khách Walk-in.',
        title: 'Không có phòng trống',
      );
      return;
    }

    context.push(
      AppRoutes.bookingFlow,
      extra: BookingFlowArgs(room: target, isWalkIn: true),
    );
  }

  Future<void> _handleCheckIn(BookingModel booking) async {
    final ok = await ref
        .read(roomsProvider.notifier)
        .confirmCheckIn(booking.roomId, bookingId: booking.id);
    if (!mounted) return;
    if (ok) {
      ToastHelper.success(
        context,
        'Đã giao chìa khóa Phòng ${booking.roomId} cho ${booking.customerName}.',
        title: 'Check-in thành công',
      );
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          'Không thể xác nhận check-in lúc này.';
      ToastHelper.error(context, err, title: 'Check-in thất bại');
    }
  }

  Future<void> _handleCancelBooking(BookingModel booking) async {
    final isHold = booking.isHolding;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isHold ? 'Xác nhận hủy giữ chỗ' : 'Xác nhận hủy đơn đặt phòng'),
        content: Text(
          'Bạn có chắc chắn muốn hủy đơn đặt ${booking.id} (Phòng ${booking.roomId})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Giữ đơn'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(isHold ? 'Hủy giữ chỗ' : 'Hủy đơn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final updated =
        await ref.read(bookingsProvider.notifier).cancelMyBooking(booking.id);
    if (!mounted) return;
    if (updated != null) {
      ToastHelper.info(
        context,
        'Đơn ${booking.id} đã được hủy bỏ và mở lại Phòng ${booking.roomId}.',
        title: 'Đã hủy đơn',
      );
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          'Không thể hủy đơn đặt phòng lúc này.';
      ToastHelper.error(context, err, title: 'Hủy đơn thất bại');
    }
  }

  void _openCheckout(BookingModel booking, List<RoomModel> rooms) {
    RoomModel? matchedRoom;
    for (final r in rooms) {
      if (r.id == booking.roomId) {
        matchedRoom = r;
        break;
      }
    }
    final nights = booking.nights > 0 ? booking.nights : 1;
    final fallbackRoom = matchedRoom ??
        RoomModel(
          id: booking.roomId,
          name: booking.roomName?.trim().isNotEmpty == true
              ? booking.roomName!.trim()
              : 'Phòng ${booking.roomId}',
          type: 'Standard',
          price: booking.totalAmount > 0 ? booking.totalAmount / nights : 0.0,
          status: RoomStatus.occupied,
          currentGuest: booking.customerName,
        );

    context.push(
      AppRoutes.adminCheckout,
      extra: CheckoutBillingArgs(room: fallbackRoom, booking: booking),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminCtx = ref.watch(adminContextProvider);
    final bookingsState = ref.watch(bookingsProvider);
    final roomsState = ref.watch(roomsProvider);

    final canCheckInOut =
        adminCtx.checkPermission(PermissionKeys.roomCheckinCheckout);
    final canCancel = adminCtx.checkPermission(PermissionKeys.cancelBooking);
    final canViewRev = adminCtx.checkPermission(PermissionKeys.viewRevenue);
    final canCreateBooking =
        adminCtx.checkPermission(PermissionKeys.createBooking);

    final filteredBookings = _applyFilters(bookingsState.bookings);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canCreateBooking
          ? FloatingActionButton.extended(
              key: const Key('admin_bookings_walkin_btn'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Đặt Walk-in',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onPressed: () => _openWalkInBooking(roomsState.rooms),
            )
          : null,
      body: Column(
        children: [
          _buildSearchAndFilters(bookingsState.bookings),
          Expanded(
            child: LuxuryRefreshIndicator(
              onRefresh: () =>
                  ref.read(adminNotificationsProvider.notifier).manualSync(),
              child: bookingsState.isLoading &&
                      !bookingsState.hasLoaded &&
                      bookingsState.bookings.isEmpty
                  ? const LuxuryListShimmer(
                      key: Key('admin_bookings_shimmer'),
                      variant: LuxuryShimmerVariant.booking,
                    )
                  : (bookingsState.errorMessage != null &&
                          bookingsState.bookings.isEmpty)
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                          children: [
                            LuxuryErrorRetryCard(
                              key: const Key('admin_bookings_error'),
                              buttonKey: const Key('admin_bookings_retry_btn'),
                              title: 'Không thể tải danh sách đơn đặt phòng',
                              message: bookingsState.errorMessage!,
                              onRetry: () => ref
                                  .read(bookingsProvider.notifier)
                                  .loadBookings(force: true),
                            ),
                          ],
                        )
                      : filteredBookings.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(16, 12, 16, 92),
                              children: [
                                _EmptyBookingsCard(
                                  hasFilters: _searchQuery.trim().isNotEmpty ||
                                      _statusFilter != 'ALL',
                                  onClearFilters: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                      _statusFilter = 'ALL';
                                    });
                                  },
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                              itemCount: filteredBookings.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final booking = filteredBookings[index];
                                final isCheckingIn = roomsState.isMutating &&
                                    roomsState.busyRoomId == booking.roomId;
                                final isCancelling = bookingsState.isUpdating &&
                                    bookingsState.cancellingBookingId ==
                                        booking.id;
                                return _AdminBookingCard(
                                  booking: booking,
                                  canViewRevenue: canViewRev,
                                  canCheckInOut: canCheckInOut,
                                  canCancel: canCancel,
                                  isCheckingIn: isCheckingIn,
                                  isCancelling: isCancelling,
                                  isAnyBusy: roomsState.isMutating ||
                                      bookingsState.isUpdating,
                                  onViewCccd: () => showCccdViewerSheet(
                                    context,
                                    booking,
                                    allBookings: bookingsState.bookings,
                                  ),
                                  onCheckIn: () => _handleCheckIn(booking),
                                  onCancel: () => _handleCancelBooking(booking),
                                  onCheckout: () =>
                                      _openCheckout(booking, roomsState.rooms),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters(List<BookingModel> allBookings) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('admin_bookings_search_field'),
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Tìm mã đơn, tên khách, SĐT, CCCD hoặc số phòng...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Xóa từ khóa',
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _statusChips) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('admin_bookings_filter_${chip.value}'),
                      selected: _statusFilter == chip.value,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.canvas,
                      side: BorderSide(
                        color: _statusFilter == chip.value
                            ? AppColors.primary
                            : AppColors.hairline,
                      ),
                      showCheckmark: false,
                      label: Text(
                        '${chip.label} (${_countForStatus(allBookings, chip.value)})',
                        style: TextStyle(
                          color: _statusFilter == chip.value
                              ? Colors.white
                              : AppColors.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _statusFilter = chip.value),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminBookingCard extends StatelessWidget {
  const _AdminBookingCard({
    required this.booking,
    required this.canViewRevenue,
    required this.canCheckInOut,
    required this.canCancel,
    required this.isCheckingIn,
    required this.isCancelling,
    required this.isAnyBusy,
    required this.onViewCccd,
    required this.onCheckIn,
    required this.onCancel,
    required this.onCheckout,
  });

  final BookingModel booking;
  final bool canViewRevenue;
  final bool canCheckInOut;
  final bool canCancel;
  final bool isCheckingIn;
  final bool isCancelling;
  final bool isAnyBusy;
  final VoidCallback onViewCccd;
  final VoidCallback onCheckIn;
  final VoidCallback onCancel;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final paidAmt = booking.paidAmount > 0 ? booking.paidAmount : 0.0;
    final registeredDep =
        booking.depositAmount > 0 ? booking.depositAmount : 0.0;
    final isPendingDeposit = registeredDep > paidAmt &&
        !booking.isCancelled &&
        !booking.isCompleted &&
        !booking.isExpiredHold;
    final remainingAmt = booking.isCompleted
        ? 0.0
        : (booking.remainingAmount > 0
            ? booking.remainingAmount
            : (booking.totalAmount - paidAmt).clamp(0.0, double.infinity));

    final cccdText = booking.cccd?.trim().isNotEmpty == true
        ? booking.cccd!.trim()
        : '---';
    final phoneText = booking.phone?.trim().isNotEmpty == true
        ? booking.phone!.trim()
        : '---';
    final roomTitle = booking.roomName?.trim().isNotEmpty == true
        ? 'Phòng ${booking.roomId} • ${booking.roomName!.trim()}'
        : 'Phòng ${booking.roomId}';

    return Card(
      key: Key('admin_booking_card_${booking.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRecessed,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Text(
                      booking.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.monoStyle(
                        fontSize: 12,
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: StatusBadge.fromStatus(booking.status, compact: true),
                ),
              ],
            ),
            if (booking.isHolding && booking.holdExpiresAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Giữ đến: ${DateFormatter.formatDateTime(booking.holdExpiresAt)}',
                style: AppTheme.monoStyle(
                  fontSize: 11.5,
                  color: AppColors.statusInfoText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              booking.customerName,
              style: const TextStyle(
                color: AppColors.onSurface,
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 14,
                      color: AppColors.onSurfaceMuted,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        phoneText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onSurfaceMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.credit_card_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'CCCD: $cccdText',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.monoStyle(
                          fontSize: 12,
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.king_bed_outlined,
                  size: 15,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '$roomTitle • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} đêm)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.onSurfaceMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (canViewRevenue) ...[
              const SizedBox(height: 10),
              Container(
                key: Key('admin_booking_money_${booking.id}'),
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    _MoneyLine(
                      label: 'Tổng tiền',
                      value: CurrencyFormatter.formatVND(booking.totalAmount),
                      valueColor: AppColors.primary,
                      isBold: true,
                    ),
                    const SizedBox(height: 4),
                    _MoneyLine(
                      label: 'Đã cọc',
                      value: CurrencyFormatter.formatVND(paidAmt),
                      valueColor: AppColors.onSurface,
                    ),
                    if (isPendingDeposit) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Chờ duyệt cọc: ${CurrencyFormatter.formatVND(registeredDep)}',
                          style: const TextStyle(
                            color: AppColors.statusPendingText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Divider(height: 1),
                    ),
                    _MoneyLine(
                      label: 'Còn lại',
                      value: CurrencyFormatter.formatVND(remainingAmt),
                      valueColor: remainingAmt > 0
                          ? AppColors.statusOccupiedText
                          : AppColors.statusAvailableText,
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LuxuryButton(
                  key: Key('booking_view_cccd_btn_${booking.id}'),
                  label: 'Xem CCCD',
                  icon: Icons.badge_outlined,
                  variant: LuxuryButtonVariant.outlineGold,
                  isSmall: true,
                  onPressed: onViewCccd,
                ),
                if (booking.isHolding && canCancel)
                  LuxuryButton(
                    key: Key('booking_cancel_hold_btn_${booking.id}'),
                    label: 'Hủy giữ chỗ',
                    icon: Icons.close_rounded,
                    variant: LuxuryButtonVariant.danger,
                    isSmall: true,
                    isLoading: isCancelling,
                    onPressed: isAnyBusy ? null : onCancel,
                  ),
                if (booking.isPendingCheckIn && canCheckInOut)
                  LuxuryButton(
                    key: Key('booking_checkin_btn_${booking.id}'),
                    label: 'Check-in',
                    icon: Icons.check_rounded,
                    variant: LuxuryButtonVariant.blue,
                    isSmall: true,
                    isLoading: isCheckingIn,
                    onPressed: isAnyBusy ? null : onCheckIn,
                  ),
                if (booking.isPendingCheckIn && canCancel)
                  LuxuryButton(
                    key: Key('booking_cancel_btn_${booking.id}'),
                    label: 'Hủy đơn',
                    icon: Icons.close_rounded,
                    variant: LuxuryButtonVariant.danger,
                    isSmall: true,
                    isLoading: isCancelling,
                    onPressed: isAnyBusy ? null : onCancel,
                  ),
                if (booking.isCheckedIn && canCheckInOut)
                  LuxuryButton(
                    key: Key('booking_checkout_btn_${booking.id}'),
                    label: 'Trả phòng & Thu tiền',
                    icon: Icons.receipt_long_rounded,
                    variant: LuxuryButtonVariant.gold,
                    isSmall: true,
                    onPressed: isAnyBusy ? null : onCheckout,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine({
    required this.label,
    required this.value,
    required this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: AppTheme.monoStyle(
                fontSize: isBold ? 13.5 : 12.5,
                color: valueColor,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyBookingsCard extends StatelessWidget {
  const _EmptyBookingsCard({
    required this.hasFilters,
    required this.onClearFilters,
  });

  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 46,
              color: AppColors.onSurfaceSubtle,
            ),
            const SizedBox(height: 12),
            const Text(
              'Không tìm thấy đơn đặt phòng nào phù hợp với điều kiện tìm kiếm.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 12),
              LuxuryButton(
                label: 'Xóa bộ lọc',
                icon: Icons.filter_alt_off_rounded,
                variant: LuxuryButtonVariant.outlineGold,
                isSmall: true,
                onPressed: onClearFilters,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
