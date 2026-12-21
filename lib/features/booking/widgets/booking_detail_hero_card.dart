import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Top summary card on booking detail showing booking ID, status, hold timer, and notices.
class BookingDetailHeroCard extends StatelessWidget {
  const BookingDetailHeroCard({
    required this.booking,
    required this.showDepositWarning,
    required this.pendingDeposit,
    super.key,
  });

  final BookingModel booking;
  final bool showDepositWarning;
  final double pendingDeposit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('MÃ ĐƠN ĐẶT PHÒNG', 'BOOKING ID'),
                      style: AppTheme.monoStyle(
                        fontSize: 10.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.id,
                      key: const Key('booking_detail_id_text'),
                      style: AppTheme.monoStyle(
                        fontSize: 20,
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              booking.isPendingPaymentVerification
                  ? StatusBadge(
                      label: booking.status,
                      type: StatusBadgeType.reserved,
                    )
                  : StatusBadge.fromStatus(booking.status),
            ],
          ),
          if (booking.createdAt != null &&
              booking.createdAt!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Ngày tạo đơn: ${DateFormatter.formatDateTimeString(booking.createdAt)}',
                'Created on: ${DateFormatter.formatDateTimeString(booking.createdAt)}',
              ),
              style: const TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 12.5,
              ),
            ),
          ],
          if (booking.isHolding && booking.holdExpiresAt != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.statusInfoBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 17,
                    color: AppColors.statusInfoText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr(
                        'Giữ chỗ đến ${DateFormatter.formatDateTime(booking.holdExpiresAt)}. Vui lòng hoàn tất chuyển khoản VietQR.',
                        'Held until ${DateFormatter.formatDateTime(booking.holdExpiresAt)}. Please complete your VietQR transfer.',
                      ),
                      style: const TextStyle(
                        color: AppColors.statusInfoText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (booking.cancelReason != null &&
              booking.cancelReason!.trim().isNotEmpty &&
              (booking.isCancelled || booking.isExpiredHold)) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceRecessed,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                context.tr(
                  'Lý do: ${booking.cancelReason!.trim()}',
                  'Reason: ${booking.cancelReason!.trim()}',
                ),
                style: const TextStyle(
                  color: AppColors.onSurfaceMuted,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
          if (booking.isPendingPaymentVerification) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('booking_detail_pending_payment_notice'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      size: 17,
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
                            'Đang chờ lễ tân xác nhận chuyển khoản VietQR.',
                            'Awaiting front-desk verification of VietQR transfer.',
                          ),
                          style: const TextStyle(
                            color: AppColors.statusPendingText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (pendingDeposit > 0) ...[
                          const SizedBox(height: 3),
                          Text(
                            context.tr(
                              'Chờ lễ tân duyệt cọc: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                              'Pending deposit approval: ${CurrencyFormatter.formatVND(pendingDeposit)}',
                            ),
                            style: const TextStyle(
                              color: AppColors.statusPendingText,
                              fontSize: 12,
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
          if (showDepositWarning) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.statusPendingBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 17,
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
        ],
      ),
    );
  }
}
