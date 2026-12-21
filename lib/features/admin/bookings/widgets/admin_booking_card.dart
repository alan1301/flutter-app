import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Card representing a single reservation inside the admin bookings list.
class AdminBookingCard extends StatelessWidget {
  const AdminBookingCard({
    super.key,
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
    this.onChangeRoom,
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
  final VoidCallback? onChangeRoom;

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
        ? context.tr(
            'Phòng ${booking.roomId} • ${booking.roomName!.trim()}',
            'Room ${booking.roomId} • ${booking.roomName!.trim()}',
          )
        : context.tr('Phòng ${booking.roomId}', 'Room ${booking.roomId}');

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
                context.tr(
                  'Giữ đến: ${DateFormatter.formatDateTime(booking.holdExpiresAt)}',
                  'Held until: ${DateFormatter.formatDateTime(booking.holdExpiresAt)}',
                ),
                style: AppTheme.monoStyle(
                  fontSize: 11.5,
                  color: AppColors.statusInfoText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (booking.isPendingPaymentVerification) ...[
              const SizedBox(height: 8),
              Container(
                key: Key('booking_pending_verify_pill_${booking.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.65),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.warningDark,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        context.tr(
                          'Chờ duyệt giao dịch ở Sổ quỹ',
                          'Awaiting ledger verification',
                        ),
                        style: const TextStyle(
                          color: AppColors.warningDark,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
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
                        context.tr('CCCD: $cccdText', 'ID: $cccdText'),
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
                    context.tr(
                      '$roomTitle • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} đêm)',
                      '$roomTitle • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} ${booking.nights == 1 ? 'night' : 'nights'})',
                    ),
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
                      label: context.tr('Tổng tiền', 'Total'),
                      value: CurrencyFormatter.formatVND(booking.totalAmount),
                      valueColor: AppColors.primary,
                      isBold: true,
                    ),
                    const SizedBox(height: 4),
                    _MoneyLine(
                      label: context.tr('Đã cọc', 'Deposit paid'),
                      value: CurrencyFormatter.formatVND(paidAmt),
                      valueColor: AppColors.onSurface,
                    ),
                    if (isPendingDeposit) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          context.tr(
                            'Chờ duyệt cọc: ${CurrencyFormatter.formatVND(registeredDep)}',
                            'Pending deposit: ${CurrencyFormatter.formatVND(registeredDep)}',
                          ),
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
                      label: context.tr('Còn lại', 'Remaining'),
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
                  label: context.tr('Xem CCCD', 'View ID'),
                  icon: Icons.badge_outlined,
                  variant: LuxuryButtonVariant.outlineGold,
                  isSmall: true,
                  onPressed: onViewCccd,
                ),
                if (booking.isHolding && canCancel)
                  LuxuryButton(
                    key: Key('booking_cancel_hold_btn_${booking.id}'),
                    label: context.tr('Hủy giữ chỗ', 'Cancel hold'),
                    icon: Icons.close_rounded,
                    variant: LuxuryButtonVariant.danger,
                    isSmall: true,
                    isLoading: isCancelling,
                    onPressed: isAnyBusy ? null : onCancel,
                  ),
                if ((booking.isPendingCheckIn ||
                        booking.isPendingPaymentVerification) &&
                    canCheckInOut)
                  LuxuryButton(
                    key: Key('booking_checkin_btn_${booking.id}'),
                    label: 'Check-in',
                    icon: Icons.check_rounded,
                    variant: LuxuryButtonVariant.blue,
                    isSmall: true,
                    isLoading: isCheckingIn,
                    onPressed: isAnyBusy ? null : onCheckIn,
                  ),
                if ((booking.isHolding ||
                        booking.isPendingPaymentVerification ||
                        booking.isPendingCheckIn ||
                        booking.isCheckedIn) &&
                    canCheckInOut &&
                    onChangeRoom != null)
                  LuxuryButton(
                    key: Key('booking_change_room_btn_${booking.id}'),
                    label: context.tr('Đổi phòng', 'Change room'),
                    icon: Icons.swap_horiz_rounded,
                    variant: LuxuryButtonVariant.outlineGold,
                    isSmall: true,
                    onPressed: isAnyBusy ? null : onChangeRoom,
                  ),
                if ((booking.isPendingCheckIn ||
                        booking.isPendingPaymentVerification) &&
                    canCancel)
                  LuxuryButton(
                    key: Key('booking_cancel_btn_${booking.id}'),
                    label: context.tr('Hủy đơn', 'Cancel'),
                    icon: Icons.close_rounded,
                    variant: LuxuryButtonVariant.danger,
                    isSmall: true,
                    isLoading: isCancelling,
                    onPressed: isAnyBusy ? null : onCancel,
                  ),
                if (booking.isCheckedIn && canCheckInOut)
                  LuxuryButton(
                    key: Key('booking_checkout_btn_${booking.id}'),
                    label: context.tr(
                      'Trả phòng & Thu tiền',
                      'Checkout & Settle',
                    ),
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
