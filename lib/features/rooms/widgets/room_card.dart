import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:shimmer/shimmer.dart';

/// Maps a canonical room status string (`RoomStatus`) to a styled [StatusBadge].
StatusBadge buildRoomStatusBadge(
  String status, {
  Key? key,
  bool compact = false,
}) {
  final normalized = status.trim();
  if (normalized == RoomStatus.available) {
    return StatusBadge(
      key: key,
      label: 'Còn trống',
      type: StatusBadgeType.available,
      compact: compact,
    );
  }
  if (normalized == RoomStatus.occupied) {
    return StatusBadge(
      key: key,
      label: 'Đang thuê',
      type: StatusBadgeType.occupied,
      compact: compact,
    );
  }
  if (normalized == RoomStatus.reserved) {
    return StatusBadge(
      key: key,
      label: 'Đã đặt',
      type: StatusBadgeType.reserved,
      compact: compact,
    );
  }
  if (normalized == RoomStatus.maintenance) {
    return StatusBadge(
      key: key,
      label: 'Bảo trì',
      type: StatusBadgeType.neutral,
      compact: compact,
    );
  }
  return StatusBadge(
    key: key,
    label: normalized.isNotEmpty ? normalized : 'Đang dọn',
    type: StatusBadgeType.cleaning,
    compact: compact,
  );
}

/// Maps date-range `availabilityState` (or falls back to physical `status`) to a [StatusBadge].
StatusBadge buildRoomAvailabilityBadge(
  RoomModel room, {
  Key? key,
  bool compact = false,
}) {
  final rawState = room.availabilityState?.trim().toUpperCase();
  if (rawState == null || rawState.isEmpty) {
    return buildRoomStatusBadge(room.status, key: key, compact: compact);
  }
  return switch (rawState) {
    RoomAvailabilityState.available => StatusBadge(
        key: key,
        label: 'Còn trống',
        type: StatusBadgeType.available,
        compact: compact,
      ),
    RoomAvailabilityState.held => StatusBadge(
        key: key,
        label: 'Đang giữ chỗ',
        type: StatusBadgeType.reserved,
        compact: compact,
      ),
    RoomAvailabilityState.booked => StatusBadge(
        key: key,
        label: 'Đã kín ngày này',
        type: StatusBadgeType.occupied,
        compact: compact,
      ),
    RoomAvailabilityState.occupied => StatusBadge(
        key: key,
        label: 'Đang thuê',
        type: StatusBadgeType.occupied,
        compact: compact,
      ),
    RoomAvailabilityState.cleaning => StatusBadge(
        key: key,
        label: 'Đang dọn',
        type: StatusBadgeType.cleaning,
        compact: compact,
      ),
    RoomAvailabilityState.maintenance => StatusBadge(
        key: key,
        label: 'Bảo trì',
        type: StatusBadgeType.neutral,
        compact: compact,
      ),
    _ => buildRoomStatusBadge(room.status, key: key, compact: compact),
  };
}

/// Renders a room image from HTTP(S) via [CachedNetworkImage] or Base64 via [Base64ImageView].
class RoomImageView extends StatelessWidget {
  const RoomImageView({
    required this.imageSource,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String? imageSource;
  final double? width;
  final double? height;
  final BoxFit fit;

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceRecessed,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: const [
          BrandLogo(width: 44, height: 36),
          SizedBox(height: 6),
          Text(
            'GRAND HOTEL',
            style: TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaticLoadingPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceRecessed,
      alignment: Alignment.center,
      child: const Icon(
        Icons.bed_rounded,
        size: 32,
        color: AppColors.onSurfaceSubtle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageSource?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _buildFallback();
    }

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: trimmed,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) => _buildStaticLoadingPlaceholder(),
        errorWidget: (context, url, error) => _buildFallback(),
      );
    }

    return Base64ImageView(
      imageSource: trimmed,
      width: width,
      height: height,
      fit: fit,
      placeholder: _buildStaticLoadingPlaceholder(),
      errorWidget: _buildFallback(),
    );
  }
}

/// Room catalog card displaying photo, category, capacity, amenities, and nightly rate.
class RoomCard extends StatelessWidget {
  const RoomCard({
    required this.room,
    required this.onTap,
    required this.onBookPressed,
    this.onViewCalendarPressed,
    this.onApplySuggestedDate,
    super.key,
  });

  final RoomModel room;
  final VoidCallback onTap;
  final VoidCallback onBookPressed;
  final VoidCallback? onViewCalendarPressed;
  final void Function(String nextDate, int nights)? onApplySuggestedDate;

  @override
  Widget build(BuildContext context) {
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
    final canBook = hasRangeData
        ? rawAvail == RoomAvailabilityState.available
        : room.isAvailable;
    final isHeld = rawAvail == RoomAvailabilityState.held;
    final isBooked = rawAvail == RoomAvailabilityState.booked;
    final isOccupied = rawAvail == RoomAvailabilityState.occupied;
    final isCleaning = rawAvail == RoomAvailabilityState.cleaning;
    final isDateBlocked = isBooked || isOccupied || isCleaning;
    final isMaintenance = rawAvail == RoomAvailabilityState.maintenance ||
        room.isMaintenance;
    final nights = room.nights ?? 1;

    return Card(
      key: Key('room_card_${room.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 196,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RoomImageView(
                    imageSource: room.image,
                    width: double.infinity,
                    height: 196,
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: buildRoomAvailabilityBadge(room, compact: true),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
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
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'PHÒNG ${room.id}',
                            style: AppTheme.monoStyle(
                              fontSize: 11,
                              color: AppColors.onSurface,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.type.toUpperCase(),
                    style: AppTheme.monoStyle(
                      fontSize: 11,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    room.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.onSurface,
                          fontSize: 19,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.bed_rounded,
                          label: bedsText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.straighten_rounded,
                          label: sizeText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.group_rounded,
                          label: 'Tối đa ${room.maxGuests} khách',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.landscape_rounded,
                          label: viewText,
                        ),
                      ),
                    ],
                  ),
                  if (isHeld) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.statusPendingBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Có khách đang chờ thanh toán VietQR',
                        style: TextStyle(
                          color: AppColors.statusPendingText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ] else if (isDateBlocked && room.nextAvailableDate != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRecessed,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_available_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Trống lại từ ${DateFormatter.formatDate(room.nextAvailableDate)}',
                              style: AppTheme.monoStyle(
                                fontSize: 12,
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              CurrencyFormatter.formatVND(room.price),
                              style: AppTheme.monoStyle(
                                fontSize: 17.5,
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasRangeData && room.estimatedTotal != null
                                  ? 'Tổng dự kiến ($nights đêm): ${CurrencyFormatter.formatVND(room.estimatedTotal!)}'
                                  : 'mỗi đêm (chưa VAT)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.onSurfaceSubtle,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (canBook)
                        LuxuryButton(
                          key: Key('room_book_btn_${room.id}'),
                          label: 'Đặt Ngay',
                          icon: Icons.calendar_month_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isSmall: true,
                          onPressed: onBookPressed,
                        )
                      else if (isHeld)
                        LuxuryButton(
                          key: Key('room_calendar_btn_${room.id}'),
                          label: 'Xem lịch ngày khác',
                          icon: Icons.calendar_today_rounded,
                          variant: LuxuryButtonVariant.outlineGold,
                          isSmall: true,
                          onPressed: onViewCalendarPressed ?? onBookPressed,
                        )
                      else if (isDateBlocked &&
                          room.nextAvailableDate != null &&
                          onApplySuggestedDate != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LuxuryButton(
                              key: Key('room_suggest_date_btn_${room.id}'),
                              label: 'Đổi ${DateFormatter.formatShortDayMonth(room.nextAvailableDate)}',
                              icon: Icons.event_repeat_rounded,
                              variant: LuxuryButtonVariant.gold,
                              isSmall: true,
                              onPressed: () => onApplySuggestedDate!(
                                room.nextAvailableDate!,
                                nights,
                              ),
                            ),
                            const SizedBox(width: 6),
                            LuxuryButton(
                              key: Key('room_calendar_btn_${room.id}'),
                              label: 'Lịch',
                              variant: LuxuryButtonVariant.outlineGold,
                              isSmall: true,
                              onPressed: onViewCalendarPressed ?? onBookPressed,
                            ),
                          ],
                        )
                      else if (isDateBlocked)
                        LuxuryButton(
                          key: Key('room_calendar_btn_${room.id}'),
                          label: 'Xem lịch',
                          icon: Icons.calendar_today_rounded,
                          variant: LuxuryButtonVariant.outlineGold,
                          isSmall: true,
                          onPressed: onViewCalendarPressed ?? onBookPressed,
                        )
                      else
                        LuxuryButton(
                          key: Key('room_unavailable_btn_${room.id}'),
                          label: isMaintenance ? 'Bảo trì' : 'Hết phòng',
                          icon: Icons.lock_outline_rounded,
                          variant: LuxuryButtonVariant.dark,
                          isSmall: true,
                          onPressed: null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmenityLine extends StatelessWidget {
  const _AmenityLine({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shimmer loading skeleton matching [RoomCard] proportions.
class RoomShimmerCard extends StatelessWidget {
  const RoomShimmerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Shimmer.fromColors(
        baseColor: AppColors.surfaceRecessed,
        highlightColor: AppColors.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 196,
              width: double.infinity,
              color: Colors.white,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 12, width: 84, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(height: 22, width: 210, color: Colors.white),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: Container(height: 14, color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(child: Container(height: 14, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Container(height: 14, color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(child: Container(height: 14, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(height: 22, width: 120, color: Colors.white),
                      Container(
                        height: 36,
                        width: 110,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusControl),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
