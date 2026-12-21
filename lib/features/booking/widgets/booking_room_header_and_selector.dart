import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Shared section card frame used across the booking flow form.
class BookingSectionCard extends StatelessWidget {
  const BookingSectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
    this.borderColor,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        side: BorderSide(color: borderColor ?? AppColors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// Inline error banner displayed when refreshing the rooms list fails during booking.
class BookingRoomsErrorBanner extends StatelessWidget {
  const BookingRoomsErrorBanner({
    required this.errorMessage,
    required this.isLoading,
    required this.onRetry,
    super.key,
  });

  final String errorMessage;
  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('booking_flow_rooms_error_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(AppColors.radiusControl),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            size: 18,
            color: AppColors.dangerDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              errorMessage,
              style: const TextStyle(
                color: AppColors.dangerDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const Key('booking_flow_rooms_banner_retry_btn'),
            onPressed: isLoading ? null : onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.dangerDark,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
            ),
            child: Text(
              context.tr('Thử lại', 'Retry'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dropdown card allowing front-desk staff to choose a room during walk-in check-in.
class BookingWalkInRoomSelectorCard extends StatelessWidget {
  const BookingWalkInRoomSelectorCard({
    required this.allRooms,
    required this.activeRoom,
    required this.isSubmitting,
    required this.onRoomSelected,
    super.key,
  });

  final List<RoomModel> allRooms;
  final RoomModel activeRoom;
  final bool isSubmitting;
  final ValueChanged<String> onRoomSelected;

  @override
  Widget build(BuildContext context) {
    final availableRooms = allRooms.where((r) => r.isAvailable).toList();
    final baseList = availableRooms.isNotEmpty ? availableRooms : allRooms;
    final options = <RoomModel>[
      if (!baseList.any((r) => r.id == activeRoom.id)) activeRoom,
      ...baseList,
    ];

    return BookingSectionCard(
      title: context.tr(
        'Chọn Phòng Walk-in Cho Khách',
        'Select Walk-in Room',
      ),
      icon: Icons.meeting_room_rounded,
      borderColor: AppColors.primaryBorder,
      child: DropdownButtonFormField<String>(
        key: const Key('walkin_room_selector'),
        initialValue: activeRoom.id,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: context.tr('Phòng lưu trú', 'Room'),
          prefixIcon: const Icon(
            Icons.vpn_key_rounded,
            color: AppColors.primary,
          ),
        ),
        items: options
            .map(
              (r) => DropdownMenuItem<String>(
                value: r.id,
                child: Text(
                  context.tr(
                    'Phòng ${r.id} - ${r.name} (${CurrencyFormatter.formatVND(r.price)}/đêm)${!r.isAvailable ? ' [${r.status}]' : ''}',
                    'Room ${r.id} - ${r.name} (${CurrencyFormatter.formatVND(r.price)}/night)${!r.isAvailable ? ' [${DomainL10n.status(r.status, isEn: true)}]' : ''}',
                  ),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            )
            .toList(growable: false),
        onChanged: isSubmitting
            ? null
            : (val) {
                if (val != null) {
                  onRoomSelected(val);
                }
              },
      ),
    );
  }
}

/// Header summary card showing thumbnail, category, title, and nightly rate of the selected room.
class BookingSelectedRoomHeader extends StatelessWidget {
  const BookingSelectedRoomHeader({
    required this.room,
    super.key,
  });

  final RoomModel room;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: RoomImageView(
                imageSource: room.image,
                width: 96,
                height: 76,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DomainL10n.roomType(
                      room.type,
                      isEn: context.isEn,
                    ).toUpperCase(),
                    style: AppTheme.monoStyle(
                      fontSize: 11,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    context.tr(
                      '${room.name} (Phòng ${room.id})',
                      '${room.name} (Room ${room.id})',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      '${CurrencyFormatter.formatVND(room.price)} / đêm',
                      '${CurrencyFormatter.formatVND(room.price)} / night',
                    ),
                    style: AppTheme.monoStyle(
                      fontSize: 13.5,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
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
