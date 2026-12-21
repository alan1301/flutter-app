import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/rooms/create_room_sheet.dart';
import 'package:hotel_mobile_app/features/admin/rooms/room_timeline_view.dart';
import 'package:hotel_mobile_app/features/admin/rooms/widgets/admin_room_card.dart';
import 'package:hotel_mobile_app/features/admin/rooms/widgets/admin_rooms_filter_bar.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Admin Room Status, 14-day Timeline, and operations console.
class AdminRoomsScreen extends ConsumerStatefulWidget {
  const AdminRoomsScreen({super.key});

  @override
  ConsumerState<AdminRoomsScreen> createState() => _AdminRoomsScreenState();
}

class _AdminRoomsScreenState extends ConsumerState<AdminRoomsScreen> {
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
          room.type.toLowerCase().contains(q) ||
          (room.currentGuest?.toLowerCase().contains(q) ?? false);
      final matchesStatus =
          _statusFilter == 'ALL' || room.status == _statusFilter;
      final matchesType = _typeFilter == 'ALL' ||
          room.type.toLowerCase().contains(_typeFilter.toLowerCase());
      return matchesSearch && matchesStatus && matchesType;
    }).toList(growable: false);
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
        context.tr(
          'Đã giao chìa khóa Phòng ${room.id} cho khách nhận phòng.',
          'Key handed over for Room ${room.id}. Guest checked in.',
        ),
        title: context.tr('Check-in thành công', 'Check-in complete'),
      );
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          context.tr(
            'Không thể xác nhận check-in lúc này.',
            'Unable to confirm check-in right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Check-in thất bại', 'Check-in failed'),
      );
    }
  }

  Future<void> _handleCompleteCleaning(RoomModel room) async {
    final saved = await ref.read(roomsProvider.notifier).completeCleaning(room);
    if (!mounted) return;
    if (saved != null) {
      if (saved.status == RoomStatus.reserved) {
        final guestSuffix = saved.currentGuest?.trim().isNotEmpty == true
            ? ' (${saved.currentGuest!.trim()})'
            : '';
        ToastHelper.info(
          context,
          context.tr(
            'Phòng ${room.id} đã dọn xong và tự động chuyển sang "Đã đặt" cho khách nhận phòng hôm nay$guestSuffix.',
            'Room ${room.id} is clean and automatically assigned to "Reserved" for today\'s arriving guest$guestSuffix.',
          ),
          title: context.tr('Hoàn tất dọn phòng', 'Housekeeping complete'),
        );
      } else {
        ToastHelper.info(
          context,
          context.tr(
            'Phòng ${room.id} đã sạch sẽ và sẵn sàng đón khách mới!',
            'Room ${room.id} is clean and ready for the next guest!',
          ),
          title: context.tr('Hoàn tất dọn phòng', 'Housekeeping complete'),
        );
      }
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          context.tr(
            'Không thể cập nhật trạng thái phòng.',
            'Unable to update room status.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Cập nhật thất bại', 'Update failed'),
      );
    }
  }

  Future<void> _handleCancelBookingFromTimeline(BookingModel booking) async {
    final updated =
        await ref.read(bookingsProvider.notifier).cancelBooking(booking.id);
    if (!mounted) return;
    if (updated != null) {
      ToastHelper.info(
        context,
        context.tr(
          'Đã hủy đơn ${booking.id} (Phòng ${booking.roomId}).',
          'Cancelled booking ${booking.id} (Room ${booking.roomId}).',
        ),
        title: context.tr('Đã hủy đơn', 'Booking cancelled'),
      );
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          context.tr(
            'Không thể hủy đơn đặt phòng lúc này.',
            'Unable to cancel this booking right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Thao tác thất bại', 'Action failed'),
      );
    }
  }

  Future<void> _confirmDeleteRoom(
    RoomModel room, {
    bool hasActiveBooking = false,
  }) async {
    if (room.isOccupied || room.isReserved || hasActiveBooking) {
      ToastHelper.error(
        context,
        hasActiveBooking && !room.isOccupied && !room.isReserved
            ? context.tr(
                'Không thể xóa Phòng ${room.id} vì đang có đơn đặt phòng còn hiệu lực.',
                'Cannot delete Room ${room.id} because it has active bookings.',
              )
            : context.tr(
                'Không thể xóa Phòng ${room.id} khi đang ở trạng thái "${room.status}".',
                'Cannot delete Room ${room.id} while status is "${DomainL10n.status(room.status, isEn: true)}".',
              ),
        title: context.tr('Không thể xóa phòng', 'Cannot delete room'),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(context.tr('Xác nhận xóa phòng', 'Confirm delete room')),
        content: Text(
          context.tr(
            'Bạn có chắc chắn muốn xóa Phòng ${room.id} (${room.name}) khỏi hệ thống?',
            'Are you sure you want to delete Room ${room.id} (${room.name})?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(context.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(context.tr('Xóa phòng', 'Delete room')),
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
        context.tr(
          'Đã xóa Phòng ${room.id} khỏi hệ thống.',
          'Deleted Room ${room.id}.',
        ),
        title: context.tr('Đã xóa phòng', 'Room deleted'),
      );
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          context.tr(
            'Không thể xóa phòng lúc này.',
            'Unable to delete this room right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Xóa phòng thất bại', 'Delete failed'),
      );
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
    final activeBookingRoomIds = <String>{
      for (final b in bookings)
        if (b.status == BookingStatus.checkedIn ||
            b.status == BookingStatus.pendingCheckIn ||
            b.status == BookingStatus.holding ||
            b.status == BookingStatus.pendingPaymentVerification)
          b.roomId,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManageRooms && _viewMode == 'list'
          ? FloatingActionButton.extended(
              key: const Key('admin_rooms_add_fab'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                context.tr('Thêm Phòng', 'Add Room'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onPressed: () => showCreateRoomSheet(context),
            )
          : null,
      body: Column(
        children: [
          AdminRoomsFilterBar(
            allRooms: roomsState.rooms,
            viewMode: _viewMode,
            searchController: _searchController,
            searchQuery: _searchQuery,
            statusFilter: _statusFilter,
            typeFilter: _typeFilter,
            onViewModeChanged: (mode) => setState(() => _viewMode = mode),
            onSearchChanged: (val) => setState(() => _searchQuery = val),
            onClearSearch: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
            onStatusFilterChanged: (val) => setState(() => _statusFilter = val),
            onTypeFilterChanged: (val) => setState(() => _typeFilter = val),
          ),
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
                                    title: context.tr(
                                      'Không thể tải danh sách phòng',
                                      'Unable to load rooms',
                                    ),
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
                                      AdminEmptyRoomsCard(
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
                                      final hasActiveBooking =
                                          activeBookingRoomIds
                                              .contains(room.id);
                                      final isProtected = room.isOccupied ||
                                          room.isReserved ||
                                          hasActiveBooking;
                                      return AdminRoomCard(
                                        room: room,
                                        upcomingCount:
                                            upcomingCountByRoom[room.id] ?? 0,
                                        canManageRooms: canManageRooms,
                                        canCheckInOut: canCheckInOut,
                                        canCreateBooking: canCreateBooking,
                                        canClean: canClean,
                                        isBusy: isRoomBusy,
                                        isAnyMutating: roomsState.isMutating,
                                        isProtectedFromDelete: isProtected,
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
                                        onDelete: () => _confirmDeleteRoom(
                                          room,
                                          hasActiveBooking: hasActiveBooking,
                                        ),
                                      );
                                    },
                                  ),
                  ),
          ),
        ],
      ),
    );
  }
}
