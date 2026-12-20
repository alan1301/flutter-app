import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/rooms/create_room_sheet.dart';
import 'package:hotel_mobile_app/features/admin/rooms/room_timeline_view.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Admin Room Status, 14-day Timeline, and Operations Console matching `RoomsView.jsx`.
class AdminRoomsScreen extends ConsumerStatefulWidget {
  const AdminRoomsScreen({super.key});

  @override
  ConsumerState<AdminRoomsScreen> createState() => _AdminRoomsScreenState();
}

class _AdminRoomsScreenState extends ConsumerState<AdminRoomsScreen> {
  static const List<({String value, String label})> _statusChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: RoomStatus.available, label: 'Trống'),
    (value: RoomStatus.occupied, label: 'Đang thuê'),
    (value: RoomStatus.reserved, label: 'Đã đặt'),
    (value: RoomStatus.cleaning, label: 'Đang dọn'),
    (value: RoomStatus.maintenance, label: 'Bảo trì'),
  ];

  static const List<({String value, String label})> _typeChips = [
    (value: 'ALL', label: 'Tất cả hạng'),
    (value: RoomFilterType.standard, label: 'Standard'),
    (value: RoomFilterType.superior, label: 'Superior'),
    (value: RoomFilterType.suite, label: 'Suite'),
    (value: RoomFilterType.villa, label: 'Villa'),
  ];

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'ALL';
  String _typeFilter = 'ALL';
  String _viewMode = 'list'; // 'list' | 'timeline'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RoomModel> _applyFilters(List<RoomModel> rooms) {
    final q = _searchQuery.trim().toLowerCase();
    return rooms.where((room) {
      final matchesSearch = q.isEmpty ||
          room.id.toLowerCase().contains(q) ||
          room.name.toLowerCase().contains(q) ||
          room.type.toLowerCase().contains(q);
      final matchesStatus =
          _statusFilter == 'ALL' || room.status == _statusFilter;
      final matchesType = _typeFilter == 'ALL' ||
          room.type.toLowerCase().contains(_typeFilter.toLowerCase());
      return matchesSearch && matchesStatus && matchesType;
    }).toList(growable: false);
  }

  int _countForStatus(List<RoomModel> rooms, String statusValue) {
    if (statusValue == 'ALL') return rooms.length;
    return rooms.where((r) => r.status == statusValue).length;
  }

  Map<String, int> _computeUpcomingCounts(List<BookingModel> bookings) {
    final todayIso = RoomsFilter.formatIsoDate(DateTime.now());
    final counts = <String, int>{};
    for (final b in bookings) {
      if ((b.isPendingCheckIn || b.isHolding) &&
          b.checkOut.compareTo(todayIso) > 0) {
        counts[b.roomId] = (counts[b.roomId] ?? 0) + 1;
      }
    }
    return counts;
  }

  Future<void> _handleConfirmCheckIn(
    RoomModel room, {
    String? explicitBookingId,
  }) async {
    final ok = await ref
        .read(roomsProvider.notifier)
        .confirmCheckIn(room.id, bookingId: explicitBookingId);
    if (!mounted) return;
    if (ok) {
      ToastHelper.success(
        context,
        'Đã giao chìa khóa Phòng ${room.id} cho khách nhận phòng.',
        title: 'Check-in thành công',
      );
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          'Không thể xác nhận check-in lúc này.';
      ToastHelper.error(context, err, title: 'Check-in thất bại');
    }
  }

  Future<void> _handleCompleteCleaning(RoomModel room) async {
    final saved = await ref.read(roomsProvider.notifier).completeCleaning(room);
    if (!mounted) return;
    if (saved != null) {
      ToastHelper.info(
        context,
        'Phòng ${room.id} đã sạch sẽ và sẵn sàng đón khách mới!',
        title: 'Hoàn tất dọn phòng',
      );
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          'Không thể cập nhật trạng thái phòng.';
      ToastHelper.error(context, err, title: 'Cập nhật thất bại');
    }
  }

  Future<void> _handleCancelBookingFromTimeline(BookingModel booking) async {
    final updated =
        await ref.read(bookingsProvider.notifier).cancelBooking(booking.id);
    if (!mounted) return;
    if (updated != null) {
      ToastHelper.info(
        context,
        'Đã hủy đơn ${booking.id} (Phòng ${booking.roomId}).',
        title: 'Đã hủy đơn',
      );
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          'Không thể hủy đơn đặt phòng lúc này.';
      ToastHelper.error(context, err, title: 'Thao tác thất bại');
    }
  }

  Future<void> _confirmDeleteRoom(RoomModel room) async {
    if (room.isOccupied || room.isReserved) {
      ToastHelper.error(
        context,
        'Không thể xóa Phòng ${room.id} khi đang ở trạng thái "${room.status}".',
        title: 'Không thể xóa phòng',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận xóa phòng'),
        content: Text(
          'Bạn có chắc chắn muốn xóa Phòng ${room.id} (${room.name}) khỏi hệ thống?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Xóa phòng'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(roomsProvider.notifier).deleteRoom(room.id);
    if (!mounted) return;
    if (ok) {
      ToastHelper.info(
        context,
        'Đã xóa Phòng ${room.id} khỏi hệ thống.',
        title: 'Đã xóa phòng',
      );
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          'Không thể xóa phòng lúc này.';
      ToastHelper.error(context, err, title: 'Xóa phòng thất bại');
    }
  }

  void _openCheckout(RoomModel room, List<BookingModel> bookings) {
    BookingModel? activeBooking;
    for (final b in bookings) {
      if (b.roomId == room.id && b.status == BookingStatus.checkedIn) {
        activeBooking = b;
        break;
      }
    }
    activeBooking ??= bookings.cast<BookingModel?>().firstWhere(
          (b) => b?.roomId == room.id,
          orElse: () => null,
        );

    context.push(
      AppRoutes.adminCheckout,
      extra: CheckoutBillingArgs(room: room, booking: activeBooking),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminCtx = ref.watch(adminContextProvider);
    final roomsState = ref.watch(roomsProvider);
    final bookings = ref.watch(bookingsProvider.select((s) => s.bookings));

    final canManageRooms = adminCtx.checkPermission(PermissionKeys.manageRooms);
    final canCheckInOut =
        adminCtx.checkPermission(PermissionKeys.roomCheckinCheckout);
    final canCreateBooking =
        adminCtx.checkPermission(PermissionKeys.createBooking);
    final canCancel = adminCtx.checkPermission(PermissionKeys.cancelBooking);
    final canClean = adminCtx.checkPermission(PermissionKeys.roomCleaning);

    final filteredRooms = _applyFilters(roomsState.rooms);
    final upcomingCountByRoom = _computeUpcomingCounts(bookings);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManageRooms && _viewMode == 'list'
          ? FloatingActionButton.extended(
              key: const Key('admin_rooms_add_fab'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Thêm Phòng',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onPressed: () => showCreateRoomSheet(context),
            )
          : null,
      body: Column(
        children: [
          _buildSearchAndFilters(roomsState.rooms),
          Expanded(
            child: _viewMode == 'timeline'
                ? RoomTimelineView(
                    rooms: filteredRooms,
                    bookings: bookings,
                    canCheckInOut: canCheckInOut,
                    canCancel: canCancel,
                    canCreateBooking: canCreateBooking,
                    onQuickWalkIn: (room) => context.push(
                      AppRoutes.bookingFlow,
                      extra: BookingFlowArgs(room: room, isWalkIn: true),
                    ),
                    onCheckIn: (b) async {
                      final r = roomsState.findById(b.roomId) ??
                          RoomModel(
                            id: b.roomId,
                            name: b.roomName ?? 'Phòng ${b.roomId}',
                            type: 'Standard',
                            price: b.totalAmount,
                          );
                      await _handleConfirmCheckIn(r, explicitBookingId: b.id);
                    },
                    onCancelBooking: _handleCancelBookingFromTimeline,
                    onOpenCheckout: (b) {
                      final r = roomsState.findById(b.roomId) ??
                          RoomModel(
                            id: b.roomId,
                            name: b.roomName ?? 'Phòng ${b.roomId}',
                            type: 'Standard',
                            price: b.totalAmount,
                            status: RoomStatus.occupied,
                            currentGuest: b.customerName,
                          );
                      context.push(
                        AppRoutes.adminCheckout,
                        extra: CheckoutBillingArgs(room: r, booking: b),
                      );
                    },
                  )
                : LuxuryRefreshIndicator(
                    onRefresh: () => ref
                        .read(adminNotificationsProvider.notifier)
                        .manualSync(),
                    child: roomsState.isLoading &&
                            !roomsState.hasLoaded &&
                            roomsState.rooms.isEmpty
                        ? const LuxuryListShimmer(
                            key: Key('admin_rooms_shimmer'),
                            variant: LuxuryShimmerVariant.room,
                          )
                        : (roomsState.errorMessage != null &&
                                roomsState.rooms.isEmpty)
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 92),
                                children: [
                                  LuxuryErrorRetryCard(
                                    key: const Key('admin_rooms_error'),
                                    buttonKey:
                                        const Key('admin_rooms_retry_btn'),
                                    title: 'Không thể tải danh sách phòng',
                                    message: roomsState.errorMessage!,
                                    onRetry: () => ref
                                        .read(roomsProvider.notifier)
                                        .loadRooms(force: true),
                                  ),
                                ],
                              )
                            : filteredRooms.isEmpty
                                ? ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 12, 16, 92),
                                    children: [
                                      _EmptyRoomsCard(
                                        hasFilters:
                                            _searchQuery.trim().isNotEmpty ||
                                                _statusFilter != 'ALL' ||
                                                _typeFilter != 'ALL',
                                        onClearFilters: () {
                                          _searchController.clear();
                                          setState(() {
                                            _searchQuery = '';
                                            _statusFilter = 'ALL';
                                            _typeFilter = 'ALL';
                                          });
                                        },
                                      ),
                                    ],
                                  )
                                : ListView.separated(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 8, 16, 92),
                                    itemCount: filteredRooms.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final room = filteredRooms[index];
                                      final isRoomBusy = roomsState.isMutating &&
                                          roomsState.busyRoomId == room.id;
                                      return _AdminRoomCard(
                                        room: room,
                                        upcomingCount:
                                            upcomingCountByRoom[room.id] ?? 0,
                                        canManageRooms: canManageRooms,
                                        canCheckInOut: canCheckInOut,
                                        canCreateBooking: canCreateBooking,
                                        canClean: canClean,
                                        isBusy: isRoomBusy,
                                        isAnyMutating: roomsState.isMutating,
                                        onTapUpcoming: () => setState(
                                          () => _viewMode = 'timeline',
                                        ),
                                        onWalkInCheckIn: () => context.push(
                                          AppRoutes.bookingFlow,
                                          extra: BookingFlowArgs(
                                            room: room,
                                            isWalkIn: true,
                                          ),
                                        ),
                                        onConfirmCheckIn: () =>
                                            _handleConfirmCheckIn(room),
                                        onCheckout: () =>
                                            _openCheckout(room, bookings),
                                        onCompleteCleaning: () =>
                                            _handleCompleteCleaning(room),
                                        onEdit: () => showCreateRoomSheet(
                                          context,
                                          roomToEdit: room,
                                        ),
                                        onDelete: () =>
                                            _confirmDeleteRoom(room),
                                      );
                                    },
                                  ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters(List<RoomModel> allRooms) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const Key('admin_rooms_mode_list'),
                  selected: _viewMode == 'list',
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.canvas,
                  side: BorderSide(
                    color: _viewMode == 'list'
                        ? AppColors.primary
                        : AppColors.hairline,
                  ),
                  showCheckmark: false,
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(
                      'Danh sách phòng',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _viewMode == 'list'
                            ? Colors.white
                            : AppColors.onSurface,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onSelected: (_) => setState(() => _viewMode = 'list'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: const Key('admin_rooms_mode_timeline'),
                  selected: _viewMode == 'timeline',
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.canvas,
                  side: BorderSide(
                    color: _viewMode == 'timeline'
                        ? AppColors.primary
                        : AppColors.hairline,
                  ),
                  showCheckmark: false,
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(
                      'Lịch 14 ngày (Timeline)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _viewMode == 'timeline'
                            ? Colors.white
                            : AppColors.onSurface,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onSelected: (_) => setState(() => _viewMode = 'timeline'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('admin_rooms_search_field'),
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Tìm số phòng, tên phòng hoặc hạng phòng...',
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
                      key: Key('admin_rooms_filter_${chip.value}'),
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
                        '${chip.label} (${_countForStatus(allRooms, chip.value)})',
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
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _typeChips) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('admin_rooms_type_filter_${chip.value}'),
                      selected: _typeFilter == chip.value,
                      selectedColor: AppColors.goldPrimary,
                      backgroundColor: AppColors.canvas,
                      side: BorderSide(
                        color: _typeFilter == chip.value
                            ? AppColors.goldPrimary
                            : AppColors.hairline,
                      ),
                      showCheckmark: false,
                      label: Text(
                        chip.label,
                        style: TextStyle(
                          color: _typeFilter == chip.value
                              ? AppColors.textOnGold
                              : AppColors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _typeFilter = chip.value),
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

class _AdminRoomCard extends StatelessWidget {
  const _AdminRoomCard({
    required this.room,
    required this.upcomingCount,
    required this.canManageRooms,
    required this.canCheckInOut,
    required this.canCreateBooking,
    required this.canClean,
    required this.isBusy,
    required this.isAnyMutating,
    required this.onTapUpcoming,
    required this.onWalkInCheckIn,
    required this.onConfirmCheckIn,
    required this.onCheckout,
    required this.onCompleteCleaning,
    required this.onEdit,
    required this.onDelete,
  });

  final RoomModel room;
  final int upcomingCount;
  final bool canManageRooms;
  final bool canCheckInOut;
  final bool canCreateBooking;
  final bool canClean;
  final bool isBusy;
  final bool isAnyMutating;
  final VoidCallback onTapUpcoming;
  final VoidCallback onWalkInCheckIn;
  final VoidCallback onConfirmCheckIn;
  final VoidCallback onCheckout;
  final VoidCallback onCompleteCleaning;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Widget? _buildOneTapActionButton() {
    if (room.isAvailable && canCheckInOut && canCreateBooking) {
      return LuxuryButton(
        key: Key('room_action_checkin_${room.id}'),
        label: 'Check-in Walk-in',
        icon: Icons.person_add_alt_1_rounded,
        variant: LuxuryButtonVariant.emerald,
        isSmall: true,
        fullWidth: true,
        onPressed: isAnyMutating ? null : onWalkInCheckIn,
      );
    }
    if (room.isReserved && canCheckInOut) {
      return LuxuryButton(
        key: Key('room_action_confirm_checkin_${room.id}'),
        label: 'Giao Chìa Khóa',
        icon: Icons.vpn_key_rounded,
        variant: LuxuryButtonVariant.blue,
        isSmall: true,
        isLoading: isBusy,
        fullWidth: true,
        onPressed: isAnyMutating ? null : onConfirmCheckIn,
      );
    }
    if (room.isOccupied && canCheckInOut) {
      return LuxuryButton(
        key: Key('room_action_checkout_${room.id}'),
        label: 'Trả Phòng & Bill',
        icon: Icons.receipt_long_rounded,
        variant: LuxuryButtonVariant.gold,
        isSmall: true,
        fullWidth: true,
        onPressed: isAnyMutating ? null : onCheckout,
      );
    }
    if (room.isCleaning && canClean) {
      return LuxuryButton(
        key: Key('room_action_clean_${room.id}'),
        label: 'Đã Dọn Xong',
        icon: Icons.cleaning_services_rounded,
        variant: LuxuryButtonVariant.dark,
        isSmall: true,
        isLoading: isBusy,
        fullWidth: true,
        onPressed: isAnyMutating ? null : onCompleteCleaning,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final actionButton = _buildOneTapActionButton();
    final guestName = room.currentGuest?.trim().isNotEmpty == true
        ? room.currentGuest!.trim()
        : '---';

    return Card(
      key: Key('admin_room_card_${room.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _CompactRoomThumbnail(imageSource: room.image),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceRecessed,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.hairline),
                            ),
                            child: Text(
                              'Phòng ${room.id}',
                              style: AppTheme.monoStyle(
                                fontSize: 12,
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          StatusBadge.fromStatus(room.status, compact: true),
                          if (upcomingCount > 0)
                            InkWell(
                              key: Key('room_upcoming_badge_${room.id}'),
                              onTap: onTapUpcoming,
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.statusInfoBg,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '+$upcomingCount lịch sắp tới',
                                  style: const TextStyle(
                                    color: AppColors.statusInfoText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        room.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${room.type} • ${CurrencyFormatter.formatVND(room.price)} / đêm',
                        style: AppTheme.monoStyle(
                          fontSize: 12.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManageRooms)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('room_action_edit_${room.id}'),
                        tooltip: 'Sửa phòng',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        onPressed: isAnyMutating ? null : onEdit,
                      ),
                      IconButton(
                        key: Key('room_action_delete_${room.id}'),
                        tooltip: 'Xóa phòng',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                          size: 20,
                        ),
                        onPressed: isAnyMutating ? null : onDelete,
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: AppColors.onSurfaceMuted,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Khách đang ở: ',
                    style: TextStyle(
                      color: AppColors.onSurfaceMuted,
                      fontSize: 12.5,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      guestName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: guestName == '---'
                            ? AppColors.onSurfaceSubtle
                            : AppColors.onSurface,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (actionButton != null) ...[
              const SizedBox(height: 10),
              actionButton,
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactRoomThumbnail extends StatelessWidget {
  const _CompactRoomThumbnail({required this.imageSource});

  final String? imageSource;

  Widget _fallbackBox() {
    return Container(
      width: 68,
      height: 68,
      color: AppColors.surfaceRecessed,
      alignment: Alignment.center,
      child: const Icon(
        Icons.meeting_room_rounded,
        size: 28,
        color: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageSource?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _fallbackBox();
    }
    return Base64ImageView(
      imageSource: trimmed,
      width: 68,
      height: 68,
      fit: BoxFit.cover,
      placeholder: _fallbackBox(),
      errorWidget: _fallbackBox(),
    );
  }
}

class _EmptyRoomsCard extends StatelessWidget {
  const _EmptyRoomsCard({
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
              Icons.meeting_room_outlined,
              size: 46,
              color: AppColors.onSurfaceSubtle,
            ),
            const SizedBox(height: 12),
            const Text(
              'Không tìm thấy phòng nào phù hợp với bộ lọc hiện tại.',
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
