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
  static const List<({IconData icon, String label})> _fiveStarAmenities = [
    (icon: Icons.wifi_rounded, label: 'Wi-Fi tốc độ cao'),
    (icon: Icons.tv_rounded, label: 'TV 4K Smart'),
    (icon: Icons.local_bar_rounded, label: 'Minibar cao cấp'),
    (icon: Icons.bathtub_outlined, label: 'Bồn tắm đá cẩm thạch'),
    (icon: Icons.ac_unit_rounded, label: 'Điều hòa trung tâm'),
    (icon: Icons.room_service_rounded, label: 'Phục vụ phòng 24/7'),
    (icon: Icons.lock_rounded, label: 'Két sắt an toàn'),
    (icon: Icons.balcony_rounded, label: 'Ban công riêng'),
  ];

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

    final bedsText = (room.beds != null && room.beds!.trim().isNotEmpty)
        ? room.beds!.trim()
        : 'Giường King Luxury';
    final sizeText = (room.size != null && room.size!.trim().isNotEmpty)
        ? room.size!.trim()
        : '38 m²';
    final viewText = (room.view != null && room.view!.trim().isNotEmpty)
        ? room.view!.trim()
        : 'Hướng biển & thành phố';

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
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.35,
                  children: [
                    _SpecTile(
                      icon: Icons.bed_rounded,
                      label: 'Loại giường',
                      value: bedsText,
                    ),
                    _SpecTile(
                      icon: Icons.straighten_rounded,
                      label: 'Diện tích',
                      value: sizeText,
                    ),
                    _SpecTile(
                      icon: Icons.landscape_rounded,
                      label: 'Tầm nhìn',
                      value: viewText,
                    ),
                    _SpecTile(
                      icon: Icons.group_rounded,
                      label: 'Sức chứa',
                      value: 'Tối đa ${room.maxGuests} khách',
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Không Gian & Trải Nghiệm',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.onSurface,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${room.name} (${room.type}) được thiết kế tinh tế với nội thất gỗ quý, ánh sáng tự nhiên ngập tràn và đầy đủ tiện nghi đẳng cấp hoàng gia dành cho kỳ nghỉ dưỡng trọn vẹn tại Grand Hotel & Resorts.',
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 14,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Tiện Nghi Chi Tiết 5 Sao',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.onSurface,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _fiveStarAmenities
                      .map(
                        (item) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppColors.radiusControl),
                            border: Border.all(color: AppColors.hairline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.icon,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                item.label,
                                style: const TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppColors.radiusCard),
                    border: Border.all(
                      color: AppColors.primaryBorder,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Row(
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Chính Sách Đặt Cọc 5 Sao',
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      _PolicyBullet(
                        text:
                            'Linh hoạt lựa chọn đặt cọc 50% giữ phòng ngay, thanh toán 100%, hoặc 0% cọc (thanh toán khi nhận phòng).',
                      ),
                      SizedBox(height: 8),
                      _PolicyBullet(
                        text:
                            'Thanh toán VietQR giữ chỗ phòng tự động trong 10 phút với đối soát giao dịch an toàn và chính xác.',
                      ),
                      SizedBox(height: 8),
                      _PolicyBullet(
                        text:
                            'Giờ nhận phòng (Check-in): 14:00 • Giờ trả phòng (Check-out): 12:00 trưa ngày hôm sau.',
                      ),
                      SizedBox(height: 8),
                      _PolicyBullet(
                        text:
                            'Quý khách vui lòng định danh CCCD / Hộ chiếu hợp lệ để hoàn tất đăng ký tạm trú theo quy định.',
                      ),
                    ],
                  ),
                ),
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

class _SpecTile extends StatelessWidget {
  const _SpecTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusControl),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.onSurfaceSubtle,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyBullet extends StatelessWidget {
  const _PolicyBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(
            Icons.check_circle_rounded,
            size: 15,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
