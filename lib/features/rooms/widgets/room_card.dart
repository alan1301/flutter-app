import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_image_view.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

export 'package:hotel_mobile_app/features/rooms/widgets/room_image_view.dart';
export 'package:hotel_mobile_app/features/rooms/widgets/room_shimmer_card.dart';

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
    final isEn = context.isEn;
    final bedsText = (room.beds != null && room.beds!.trim().isNotEmpty)
        ? DomainL10n.roomMeta(room.beds!.trim(), isEn: isEn)
        : context.tr('Giường King Luxury', 'Luxury King Bed');
    final sizeText = (room.size != null && room.size!.trim().isNotEmpty)
        ? room.size!.trim()
        : '38 m²';
    final viewText = (room.view != null && room.view!.trim().isNotEmpty)
        ? DomainL10n.roomMeta(room.view!.trim(), isEn: isEn)
        : context.tr('Hướng biển & thành phố', 'Ocean & city view');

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
                            context.tr('PHÒNG ${room.id}', 'ROOM ${room.id}'),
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
                    DomainL10n.roomType(room.type, isEn: isEn).toUpperCase(),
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
                          label: context.tr(
                            'Tối đa ${room.maxGuests} khách',
                            'Up to ${room.maxGuests} guests',
                          ),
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
                      child: Text(
                        context.tr(
                          'Có khách đang chờ thanh toán VietQR',
                          'Another guest is completing VietQR payment',
                        ),
                        style: const TextStyle(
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
                              context.tr(
                                'Trống lại từ ${DateFormatter.formatDate(room.nextAvailableDate)}',
                                'Available from ${DateFormatter.formatDate(room.nextAvailableDate)}',
                              ),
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
                                  ? context.tr(
                                      'Tổng dự kiến ($nights đêm): ${CurrencyFormatter.formatVND(room.estimatedTotal!)}',
                                      'Est. total ($nights nights): ${CurrencyFormatter.formatVND(room.estimatedTotal!)}',
                                    )
                                  : context.tr(
                                      'mỗi đêm (chưa VAT)',
                                      'per night (excl. VAT)',
                                    ),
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
                          label: context.tr('Đặt Ngay', 'Book Now'),
                          icon: Icons.calendar_month_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isSmall: true,
                          onPressed: onBookPressed,
                        )
                      else if (isHeld)
                        LuxuryButton(
                          key: Key('room_calendar_btn_${room.id}'),
                          label: context.tr(
                            'Xem lịch ngày khác',
                            'Other dates',
                          ),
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
                              label: context.tr(
                                'Đổi ${DateFormatter.formatShortDayMonth(room.nextAvailableDate)}',
                                'Try ${DateFormatter.formatShortDayMonth(room.nextAvailableDate)}',
                              ),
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
                              label: context.tr('Lịch', 'Calendar'),
                              variant: LuxuryButtonVariant.outlineGold,
                              isSmall: true,
                              onPressed: onViewCalendarPressed ?? onBookPressed,
                            ),
                          ],
                        )
                      else if (isDateBlocked)
                        LuxuryButton(
                          key: Key('room_calendar_btn_${room.id}'),
                          label: context.tr('Xem lịch', 'Calendar'),
                          icon: Icons.calendar_today_rounded,
                          variant: LuxuryButtonVariant.outlineGold,
                          isSmall: true,
                          onPressed: onViewCalendarPressed ?? onBookPressed,
                        )
                      else
                        LuxuryButton(
                          key: Key('room_unavailable_btn_${room.id}'),
                          label: isMaintenance
                              ? context.tr('Bảo trì', 'Maintenance')
                              : context.tr('Hết phòng', 'Sold out'),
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
