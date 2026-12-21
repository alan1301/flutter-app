import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Card displaying a single room's status, upcoming bookings badge, and 1-tap actions.
class AdminRoomCard extends StatelessWidget {
  const AdminRoomCard({
    super.key,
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
    this.isProtectedFromDelete = false,
  });

  final RoomModel room;
  final int upcomingCount;
  final bool canManageRooms;
  final bool canCheckInOut;
  final bool canCreateBooking;
  final bool canClean;
  final bool isBusy;
  final bool isAnyMutating;
  final bool isProtectedFromDelete;
  final VoidCallback onTapUpcoming;
  final VoidCallback onWalkInCheckIn;
  final VoidCallback onConfirmCheckIn;
  final VoidCallback onCheckout;
  final VoidCallback onCompleteCleaning;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Widget? _buildOneTapActionButton(BuildContext context) {
    if (room.isAvailable && (canCheckInOut || canCreateBooking)) {
      return LuxuryButton(
        key: Key('room_action_checkin_${room.id}'),
        label: context.tr('Check-in Walk-in', 'Walk-in Check-in'),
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
        label: context.tr('Giao Chìa Khóa', 'Hand Over Key'),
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
        label: context.tr('Trả Phòng & Bill', 'Checkout & Bill'),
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
        label: context.tr('Đã Dọn Xong', 'Mark Clean'),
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
    final actionButton = _buildOneTapActionButton(context);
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
                              context.tr('Phòng ${room.id}', 'Room ${room.id}'),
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
                                  context.tr(
                                    '+$upcomingCount lịch sắp tới',
                                    '+$upcomingCount upcoming',
                                  ),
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
                        context.tr(
                          '${room.type} • ${CurrencyFormatter.formatVND(room.price)} / đêm',
                          '${DomainL10n.roomType(room.type, isEn: true)} • ${CurrencyFormatter.formatVND(room.price)} / night',
                        ),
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
                        tooltip: context.tr('Sửa phòng', 'Edit room'),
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
                        tooltip: isProtectedFromDelete
                            ? context.tr(
                                'Không thể xóa phòng đang có khách hoặc đơn đặt hiệu lực',
                                'Cannot delete a room with an active guest or booking',
                              )
                            : context.tr('Xóa phòng', 'Delete room'),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: isProtectedFromDelete
                              ? AppColors.onSurfaceSubtle
                              : AppColors.danger,
                          size: 20,
                        ),
                        onPressed: (isAnyMutating || isProtectedFromDelete)
                            ? null
                            : onDelete,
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
                  Text(
                    context.tr('Khách đang ở: ', 'Current guest: '),
                    style: const TextStyle(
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

/// Empty state card shown when no rooms match current admin filters.
class AdminEmptyRoomsCard extends StatelessWidget {
  const AdminEmptyRoomsCard({
    super.key,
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
            Text(
              context.tr(
                'Không tìm thấy phòng nào phù hợp với bộ lọc hiện tại.',
                'No rooms match your current filters.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 12),
              LuxuryButton(
                label: context.tr('Xóa bộ lọc', 'Clear filters'),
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
