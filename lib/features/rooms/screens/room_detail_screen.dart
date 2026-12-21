import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_detail_specs_and_policy.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Architectural Light Luxury room detail screen with 5-star deposit policy and sticky booking bar.
class RoomDetailScreen extends ConsumerStatefulWidget {
  const RoomDetailScreen({
    required this.roomId,
    super.key,
    this.initialRoom,
  });

  final String roomId;
  final RoomModel? initialRoom;

  @override
  ConsumerState<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends ConsumerState<RoomDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final state = ref.read(roomsProvider);
      if (state.findById(widget.roomId) == null && !state.hasLoaded) {
        ref.read(roomsProvider.notifier).loadRooms();
      }
    });
  }

  bool _isBookable(RoomModel room) {
    final raw = room.availabilityState?.trim().toUpperCase();
    if (raw != null && raw.isNotEmpty) {
      return raw == RoomAvailabilityState.available;
    }
    return room.isAvailable;
  }

  void _handleBookRoom(RoomModel room, {bool allowCalendarInspect = false}) {
    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated) {
      ToastHelper.info(
        context,
        'Vui lòng đăng nhập hoặc đăng ký kèm CCCD để đặt phòng.',
        title: 'Yêu cầu đăng nhập',
      );
      context.push(AppRoutes.login);
      return;
    }

    if (!allowCalendarInspect && !_isBookable(room)) {
      ToastHelper.error(
        context,
        'Phòng này hiện không còn khả dụng.',
        title: 'Thông báo',
      );
      return;
    }

    final filter = ref.read(roomsProvider).filter;
    context.push(
      AppRoutes.bookingFlow,
      extra: BookingFlowArgs(
        room: room,
        initialCheckIn: filter.checkIn,
        initialCheckOut: filter.checkOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomsState = ref.watch(roomsProvider);
    final room = roomsState.findDisplayRoomById(widget.roomId) ?? widget.initialRoom;

    if (room == null) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: Text('PHÒNG ${widget.roomId}')),
        body: Center(
          child: roomsState.isLoading && !roomsState.hasLoaded
              ? const CircularProgressIndicator(color: AppColors.primary)
              : roomsState.errorMessage != null
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: LuxuryErrorRetryCard(
                        key: const Key('room_detail_error'),
                        buttonKey: const Key('room_detail_retry_btn'),
                        title: 'Không thể tải thông tin phòng',
                        message: roomsState.errorMessage!,
                        onRetry: () => ref
                            .read(roomsProvider.notifier)
                            .loadRooms(force: true),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.hotel_rounded,
                            size: 46,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Không tìm thấy thông tin phòng ${widget.roomId}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          LuxuryButton(
                            label: 'Quay lại',
                            variant: LuxuryButtonVariant.gold,
                            isSmall: true,
                            onPressed: () => context.pop(),
                          ),
                        ],
                      ),
                    ),
        ),
      );
    }

    final rawAvail = room.availabilityState?.trim().toUpperCase();
    final hasRangeData = rawAvail != null && rawAvail.isNotEmpty;
    final canBook = _isBookable(room);
    final canPickOtherDates =
        rawAvail == RoomAvailabilityState.held ||
        rawAvail == RoomAvailabilityState.booked ||
        rawAvail == RoomAvailabilityState.occupied ||
        rawAvail == RoomAvailabilityState.cleaning;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.onSurface,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: AppColors.surface.withValues(alpha: 0.92),
                child: IconButton(
                  key: const Key('room_detail_back_btn'),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.onSurface,
                  ),
                  onPressed: () => context.pop(),
                  tooltip: 'Quay lại',
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  RoomImageView(
                    imageSource: room.image,
                    width: double.infinity,
                    height: 280,
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.94),
                              borderRadius:
                                  BorderRadius.circular(AppColors.radiusFull),
                              border: Border.all(color: AppColors.hairline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.vpn_key_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'PHÒNG ${room.id}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.monoStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurface,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: buildRoomAvailabilityBadge(room),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        room.type.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.monoStyle(
                          fontSize: 11.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusFull),
                          border: Border.all(color: AppColors.primaryBorder),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '5.0 • Chuẩn 5 Sao Quốc Tế',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  room.name,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.onSurface,
                        fontSize: 25,
                      ),
                ),
                if (hasRangeData && !canBook && room.nextAvailableDate != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius:
                          BorderRadius.circular(AppColors.radiusControl),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Khoảng ngày đang chọn đã kín. Gợi ý trống lại từ ${DateFormatter.formatDate(room.nextAvailableDate)}.',
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                RoomDetailSpecsAndPolicy(room: room),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Giá mỗi đêm',
                        style: TextStyle(
                          color: AppColors.onSurfaceSubtle,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatVND(room.price),
                          style: AppTheme.monoStyle(
                            fontSize: 18,
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Text(
                        'Chưa bao gồm VAT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.onSurfaceMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  flex: 3,
                  child: canBook
                      ? LuxuryButton(
                          key: const Key('room_detail_book_btn'),
                          label: 'Đặt Phòng Ngay',
                          icon: Icons.calendar_month_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isSmall: MediaQuery.sizeOf(context).width < 360,
                          onPressed: () => _handleBookRoom(room),
                        )
                      : canPickOtherDates
                          ? LuxuryButton(
                              key: const Key('room_detail_calendar_btn'),
                              label: 'Xem Lịch Ngày Khác',
                              icon: Icons.calendar_today_rounded,
                              variant: LuxuryButtonVariant.outlineGold,
                              isSmall: MediaQuery.sizeOf(context).width < 360,
                              onPressed: () => _handleBookRoom(
                                room,
                                allowCalendarInspect: true,
                              ),
                            )
                          : LuxuryButton(
                              key: const Key('room_detail_unavailable_btn'),
                              label: room.isMaintenance ? 'Bảo trì' : 'Hết phòng',
                              icon: Icons.lock_outline_rounded,
                              variant: LuxuryButtonVariant.dark,
                              isSmall: MediaQuery.sizeOf(context).width < 360,
                              onPressed: null,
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
