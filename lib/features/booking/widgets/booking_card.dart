import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:shimmer/shimmer.dart';

/// Architectural Light Luxury customer booking summary card displaying status, stay dates,
/// hold expiry TTL (for `Đang giữ chỗ`), payment breakdown, and quick actions.
class BookingCard extends StatelessWidget {
  const BookingCard({
    required this.booking,
    required this.onTap,
    this.onResumeQrPressed,
    this.onCancelHoldPressed,
    super.key,
  });

  final BookingModel booking;
  final VoidCallback onTap;
  final VoidCallback? onResumeQrPressed;
  final VoidCallback? onCancelHoldPressed;

  String _formatHoldExpiry(DateTime dt) => DateFormatter.formatDateTime(dt);

  @override
  Widget build(BuildContext context) {
    final paidAmount = booking.paidAmount < 0 ? 0.0 : booking.paidAmount;
    final pendingDeposit =
        (booking.depositAmount - paidAmount).clamp(0.0, double.infinity);
    final isTerminal =
        booking.isCancelled || booking.isExpiredHold || booking.isCompleted;
    final hasPendingDeposit = booking.depositAmount > paidAmount && !isTerminal;
    final isNoDeposit = booking.depositAmount <= 0 && paidAmount <= 0;
    final showDepositApprovalWarning =
        booking.depositAmount > paidAmount && booking.isPendingCheckIn;
    final roomTitle =
        booking.roomName != null && booking.roomName!.trim().isNotEmpty
            ? context.tr(
                'Phòng ${booking.roomId} • ${booking.roomName!.trim()}',
                'Room ${booking.roomId} • ${booking.roomName!.trim()}',
              )
            : context.tr('Phòng ${booking.roomId}', 'Room ${booking.roomId}');

    return Card(
      key: Key('booking_card_${booking.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                        vertical: 5,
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
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: booking.isPendingPaymentVerification
                        ? StatusBadge(
                            label: booking.status,
                            type: StatusBadgeType.reserved,
                            compact: true,
                          )
                        : StatusBadge.fromStatus(booking.status, compact: true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.king_bed_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      roomTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 16,
                    color: AppColors.onSurfaceMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr(
                        '${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} đêm)',
                        '${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} ${booking.nights == 1 ? 'night' : 'nights'})',
                      ),
                      style: AppTheme.monoStyle(
                        fontSize: 12.5,
                        color: AppColors.onSurfaceMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (booking.isHolding) ...[
                const SizedBox(height: 10),
                Container(
                  key: Key('booking_hold_notice_${booking.id}'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusInfoBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.statusInfoDot.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: AppColors.statusInfoText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          booking.holdExpiresAt != null
                              ? context.tr(
                                  'Hết hạn giữ chỗ: ${_formatHoldExpiry(booking.holdExpiresAt!)}',
                                  'Hold expires: ${_formatHoldExpiry(booking.holdExpiresAt!)}',
                                )
                              : context.tr(
                                  'Đang giữ chỗ 10 phút chờ thanh toán VietQR',
                                  'Room held for 10 minutes awaiting VietQR payment',
                                ),
                          style: const TextStyle(
                            color: AppColors.statusInfoText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (booking.isPendingPaymentVerification) ...[
                const SizedBox(height: 10),
                Container(
                  key: Key('booking_pending_payment_notice_${booking.id}'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusPendingBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.statusPendingDot.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.hourglass_top_rounded,
                          size: 16,
                          color: AppColors.statusPendingText,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'Đang chờ lễ tân xác nhận chuyển khoản VietQR',
                                'Awaiting front-desk verification of VietQR transfer',
                              ),
                              style: const TextStyle(
                                color: AppColors.statusPendingText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (pendingDeposit > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                context.tr(
                                  'Chờ lễ tân duyệt cọc: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                                  'Pending deposit approval: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                                ),
                                style: const TextStyle(
                                  color: AppColors.statusPendingText,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    _AmountRow(
                      label: context.tr('Tổng tiền', 'Total'),
                      value: CurrencyFormatter.formatVND(booking.totalAmount),
                      valueColor: AppColors.onSurface,
                      isBold: true,
                    ),
                    if (booking.loyaltyDiscountAmount > 0) ...[
                      const SizedBox(height: 4),
                      _AmountRow(
                        label: context.tr(
                          'Đã giảm (-${booking.loyaltyDiscountPercent}%)',
                          'Discount (-${booking.loyaltyDiscountPercent}%)',
                        ),
                        value:
                            '- ${CurrencyFormatter.formatVND(booking.loyaltyDiscountAmount)}',
                        valueColor: AppColors.statusAvailableText,
                      ),
                    ],
                    const SizedBox(height: 6),
                    _AmountRow(
                      label: context.tr('Đã cọc', 'Deposit paid'),
                      value: CurrencyFormatter.formatVND(paidAmount),
                      valueColor: AppColors.statusAvailableText,
                    ),
                    if (hasPendingDeposit) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          context.tr(
                            'Chờ duyệt: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                            'Pending approval: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                          ),
                          style: AppTheme.monoStyle(
                            fontSize: 11.5,
                            color: AppColors.statusPendingText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ] else if (isNoDeposit) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          context.tr('Không cọc', 'No deposit'),
                          style: const TextStyle(
                            color: AppColors.onSurfaceSubtle,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Divider(height: 1),
                    ),
                    _AmountRow(
                      label: context.tr('Số tiền còn lại', 'Remaining balance'),
                      value:
                          CurrencyFormatter.formatVND(booking.remainingAmount),
                      valueColor: booking.remainingAmount > 0
                          ? AppColors.statusOccupiedText
                          : AppColors.statusAvailableText,
                      isBold: true,
                    ),
                  ],
                ),
              ),
              if (showDepositApprovalWarning) ...[
                const SizedBox(height: 10),
                Container(
                  key: Key('booking_deposit_warning_${booking.id}'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusPendingBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.statusPendingDot.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hourglass_top_rounded,
                        size: 16,
                        color: AppColors.statusPendingText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr(
                            'Chờ lễ tân duyệt cọc: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                            'Pending deposit approval: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                          ),
                          style: const TextStyle(
                            color: AppColors.statusPendingText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (booking.isHolding &&
                  (onResumeQrPressed != null || onCancelHoldPressed != null)) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (onResumeQrPressed != null)
                      Expanded(
                        child: LuxuryButton(
                          key: Key('booking_resume_qr_btn_${booking.id}'),
                          label: context.tr('Quét QR ngay', 'Scan QR'),
                          icon: Icons.qr_code_2_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isSmall: true,
                          fullWidth: true,
                          onPressed: onResumeQrPressed,
                        ),
                      ),
                    if (onResumeQrPressed != null &&
                        onCancelHoldPressed != null)
                      const SizedBox(width: 8),
                    if (onCancelHoldPressed != null)
                      Expanded(
                        child: LuxuryButton(
                          key: Key('booking_cancel_hold_btn_${booking.id}'),
                          label: context.tr('Hủy giữ chỗ', 'Cancel hold'),
                          icon: Icons.cancel_outlined,
                          variant: LuxuryButtonVariant.danger,
                          isSmall: true,
                          fullWidth: true,
                          onPressed: onCancelHoldPressed,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    context.tr('Xem chi tiết', 'View details'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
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
                fontSize: isBold ? 13.5 : 13,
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

/// Shimmer loading skeleton matching [BookingCard] proportions.
class BookingShimmerCard extends StatelessWidget {
  const BookingShimmerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Shimmer.fromColors(
        baseColor: AppColors.surfaceRecessed,
        highlightColor: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: 24,
                    width: 96,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  Container(
                    height: 24,
                    width: 108,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(height: 18, width: 210, color: Colors.white),
              const SizedBox(height: 8),
              Container(height: 14, width: 170, color: Colors.white),
              const SizedBox(height: 14),
              Container(
                height: 86,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
