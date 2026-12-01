import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:shimmer/shimmer.dart';

/// Luxury customer booking summary card displaying status, stay dates,
/// payment breakdown, and pending deposit approval banner when applicable.
class BookingCard extends StatelessWidget {
  const BookingCard({
    required this.booking,
    required this.onTap,
    super.key,
  });

  final BookingModel booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pendingDeposit =
        (booking.depositAmount - booking.paidAmount).clamp(0.0, double.infinity);
    final showDepositApprovalWarning =
        booking.depositAmount > booking.paidAmount &&
            booking.status == BookingStatus.pendingCheckIn;
    final roomTitle = booking.roomName != null && booking.roomName!.trim().isNotEmpty
        ? 'Phòng ${booking.roomId} • ${booking.roomName!.trim()}'
        : 'Phòng ${booking.roomId}';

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
                        color: AppColors.navyDark,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        booking.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.goldLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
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
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.king_bed_rounded,
                    size: 18,
                    color: AppColors.goldDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      roomTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.navyDark,
                            fontWeight: FontWeight.w700,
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
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${booking.checkIn} → ${booking.checkOut} (${booking.nights} đêm)',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(AppColors.radiusMd),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Column(
                  children: [
                    _AmountRow(
                      label: 'Tổng tiền',
                      value: CurrencyFormatter.formatVND(booking.totalAmount),
                      valueColor: AppColors.navyDark,
                      isBold: true,
                    ),
                    const SizedBox(height: 6),
                    _AmountRow(
                      label: 'Đã thanh toán',
                      value: CurrencyFormatter.formatVND(booking.paidAmount),
                      valueColor: AppColors.successDark,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Divider(height: 1),
                    ),
                    _AmountRow(
                      label: 'Số tiền còn lại',
                      value:
                          CurrencyFormatter.formatVND(booking.remainingAmount),
                      valueColor: booking.remainingAmount > 0
                          ? AppColors.dangerDark
                          : AppColors.successDark,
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
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hourglass_top_rounded,
                        size: 16,
                        color: AppColors.warningDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Chờ lễ tân duyệt cọc: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                          style: const TextStyle(
                            color: AppColors.warningDark,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Xem chi tiết',
                    style: TextStyle(
                      color: AppColors.goldDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.goldDark,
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
              color: AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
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
              style: TextStyle(
                color: valueColor,
                fontSize: isBold ? 13.5 : 13,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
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
        baseColor: const Color(0xFFE2E8F0),
        highlightColor: const Color(0xFFF8FAFC),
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
                  borderRadius: BorderRadius.circular(AppColors.radiusMd),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
