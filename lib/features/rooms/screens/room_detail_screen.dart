import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Full-bleed luxury room detail screen with 5-star deposit policy and sticky booking bar.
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

  void _handleBookRoom(RoomModel room) {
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

    if (!room.isAvailable) {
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
    final room = roomsState.findById(widget.roomId) ?? widget.initialRoom;

    if (room == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(title: Text('PHÒNG ${widget.roomId}')),
        body: Center(
          child: roomsState.isLoading
              ? const CircularProgressIndicator(color: AppColors.goldPrimary)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.hotel_rounded,
                        size: 46,
                        color: AppColors.goldDark,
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

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppColors.navyDark,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: AppColors.navyDark.withValues(alpha: 0.72),
                child: IconButton(
                  key: const Key('room_detail_back_btn'),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.goldPrimary,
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
                    height: 300,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.navyDark.withValues(alpha: 0.45),
                          Colors.transparent,
                          AppColors.navyDark.withValues(alpha: 0.82),
                        ],
                        stops: const [0.0, 0.42, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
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
                              color: AppColors.navyDark.withValues(alpha: 0.85),
                              borderRadius:
                                  BorderRadius.circular(AppColors.radiusFull),
                              border: Border.all(
                                color: AppColors.goldPrimary
                                    .withValues(alpha: 0.65),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.vpn_key_rounded,
                                  size: 14,
                                  color: AppColors.goldPrimary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'PHÒNG ${room.id}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: buildRoomStatusBadge(room.status),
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
                        style: const TextStyle(
                          color: AppColors.goldDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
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
                          color: AppColors.goldPrimary.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusFull),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: AppColors.goldDark,
                            ),
                            SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '5.0 • Chuẩn 5 Sao Quốc Tế',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.navyDark,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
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
                        color: AppColors.navyDark,
                        fontSize: 26,
                      ),
                ),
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
                        color: AppColors.navyDark,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${room.name} (${room.type}) được thiết kế tinh tế với nội thất gỗ quý, ánh sáng tự nhiên ngập tràn và đầy đủ tiện nghi đẳng cấp hoàng gia dành cho kỳ nghỉ dưỡng trọn vẹn tại Grand Hotel & Resorts.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Tiện Nghi Chi Tiết 5 Sao',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.navyDark,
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
                            color: AppColors.surfaceWhite,
                            borderRadius:
                                BorderRadius.circular(AppColors.radiusMd),
                            border: Border.all(color: AppColors.borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.icon,
                                size: 16,
                                color: AppColors.goldDark,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                item.label,
                                style: const TextStyle(
                                  color: AppColors.textMain,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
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
                    color: AppColors.goldPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppColors.radiusLg),
                    border: Border.all(
                      color: AppColors.goldPrimary.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: AppColors.goldDark,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Chính Sách Đặt Cọc 5 Sao',
                              style: TextStyle(
                                color: AppColors.navyDark,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const _PolicyBullet(
                        text:
                            'Linh hoạt lựa chọn đặt cọc 50% giữ phòng ngay, thanh toán 100%, hoặc 0% cọc (thanh toán khi nhận phòng).',
                      ),
                      const SizedBox(height: 8),
                      const _PolicyBullet(
                        text:
                            'Hỗ trợ thanh toán chuẩn NAPAS 24/7 qua VietQR, Thẻ tín dụng quốc tế hoặc Tiền mặt tại quầy lễ tân.',
                      ),
                      const SizedBox(height: 8),
                      const _PolicyBullet(
                        text:
                            'Giờ nhận phòng (Check-in): 14:00 • Giờ trả phòng (Check-out): 12:00 trưa ngày hôm sau.',
                      ),
                      const SizedBox(height: 8),
                      const _PolicyBullet(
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
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          border: const Border(top: BorderSide(color: AppColors.borderColor)),
          boxShadow: [
            BoxShadow(
              color: AppColors.navyDark.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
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
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatVND(room.price),
                          style: const TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Text(
                        'Chưa bao gồm VAT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  flex: 3,
                  child: room.isAvailable
                      ? LuxuryButton(
                          key: const Key('room_detail_book_btn'),
                          label: 'Đặt Phòng Ngay',
                          icon: Icons.calendar_month_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isSmall: MediaQuery.sizeOf(context).width < 360,
                          onPressed: () => _handleBookRoom(room),
                        )
                      : LuxuryButton(
                          key: const Key('room_detail_unavailable_btn'),
                          label: 'Hết phòng',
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
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.goldPrimary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.goldDark),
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
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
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
            color: AppColors.goldDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textMain,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
