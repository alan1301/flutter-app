import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Opens the quick-action modal sheet for a booking tapped on the 14-day timeline.
Future<void> showTimelineBookingSheet(
  BuildContext context, {
  required BookingModel booking,
  required bool canCheckInOut,
  required bool canCancel,
  required Future<void> Function(BookingModel booking) onCheckIn,
  required Future<void> Function(BookingModel booking) onCancelBooking,
  required void Function(BookingModel booking) onOpenCheckout,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    booking.id,
                    style: AppTheme.monoStyle(
                      fontSize: 15,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  StatusBadge.fromStatus(booking.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                booking.customerName,
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sheetCtx.tr(
                  'Phòng ${booking.roomId} • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} đêm)',
                  'Room ${booking.roomId} • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} ${booking.nights == 1 ? 'night' : 'nights'})',
                ),
                style: AppTheme.monoStyle(
                  fontSize: 12.5,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              if (booking.phone != null && booking.phone!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    sheetCtx.tr(
                      'SĐT: ${booking.phone} · CCCD: ${booking.cccd ?? '---'}',
                      'Phone: ${booking.phone} · ID: ${booking.cccd ?? '---'}',
                    ),
                    style: const TextStyle(
                      color: AppColors.onSurfaceMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              if (booking.isHolding && booking.holdExpiresAt != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.statusInfoBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    sheetCtx.tr(
                      'Giữ đến: ${DateFormatter.formatDateTime(booking.holdExpiresAt)}',
                      'Held until: ${DateFormatter.formatDateTime(booking.holdExpiresAt)}',
                    ),
                    style: const TextStyle(
                      color: AppColors.statusInfoText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    _TimelineMoneyRow(
                      label: sheetCtx.tr('Tổng tiền', 'Total'),
                      value: CurrencyFormatter.formatVND(booking.totalAmount),
                    ),
                    const SizedBox(height: 4),
                    _TimelineMoneyRow(
                      label: sheetCtx.tr('Đã thanh toán', 'Paid'),
                      value: CurrencyFormatter.formatVND(booking.paidAmount),
                    ),
                    const SizedBox(height: 4),
                    _TimelineMoneyRow(
                      label: sheetCtx.tr('Còn lại', 'Remaining'),
                      value:
                          CurrencyFormatter.formatVND(booking.remainingAmount),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (booking.isPendingCheckIn && canCheckInOut)
                    LuxuryButton(
                      label: 'Check-in',
                      icon: Icons.check_rounded,
                      variant: LuxuryButtonVariant.blue,
                      isSmall: true,
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        onCheckIn(booking);
                      },
                    ),
                  if ((booking.isPendingCheckIn || booking.isHolding) &&
                      canCancel)
                    LuxuryButton(
                      label: booking.isHolding
                          ? sheetCtx.tr('Hủy giữ chỗ', 'Cancel hold')
                          : sheetCtx.tr('Hủy đơn', 'Cancel'),
                      icon: Icons.close_rounded,
                      variant: LuxuryButtonVariant.danger,
                      isSmall: true,
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        onCancelBooking(booking);
                      },
                    ),
                  if (booking.isCheckedIn && canCheckInOut)
                    LuxuryButton(
                      label: sheetCtx.tr('Trả phòng & Bill', 'Checkout & Bill'),
                      icon: Icons.receipt_long_rounded,
                      variant: LuxuryButtonVariant.gold,
                      isSmall: true,
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        onOpenCheckout(booking);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _TimelineMoneyRow extends StatelessWidget {
  const _TimelineMoneyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 12.5,
          ),
        ),
        Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: 13,
            color: AppColors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
