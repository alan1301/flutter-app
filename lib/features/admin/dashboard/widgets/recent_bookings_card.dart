import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/dashboard_toolbar.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Card displaying the 5 most recent bookings on the admin dashboard.
class RecentBookingsCard extends StatelessWidget {
  const RecentBookingsCard({
    super.key,
    required this.bookings,
    required this.canViewRev,
    required this.onViewAll,
  });

  final List<BookingModel> bookings;
  final bool canViewRev;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final topFive = bookings.take(5).toList(growable: false);

    return DashboardSectionCard(
      key: const Key('dashboard_recent_bookings_card'),
      title: context.tr(
        'Top 5 Đơn Đặt Phòng Mới Nhất',
        'Top 5 Latest Bookings',
      ),
      icon: Icons.receipt_long_rounded,
      trailing: TextButton(
        onPressed: onViewAll,
        child: Text(context.tr('Xem tất cả', 'View all')),
      ),
      child: topFive.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  context.tr(
                    'Chưa có đơn đặt phòng nào.',
                    'No bookings yet.',
                  ),
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < topFive.length; i++) ...[
                  if (i > 0) const Divider(height: 14),
                  _BookingSummaryRow(
                    booking: topFive[i],
                    canViewRev: canViewRev,
                  ),
                ],
              ],
            ),
    );
  }
}

class _BookingSummaryRow extends StatelessWidget {
  const _BookingSummaryRow({
    required this.booking,
    required this.canViewRev,
  });

  final BookingModel booking;
  final bool canViewRev;

  @override
  Widget build(BuildContext context) {
    final cccdText =
        booking.cccd?.trim().isNotEmpty == true ? booking.cccd! : '---';
    final hasPendingDeposit = booking.depositAmount > booking.paidAmount &&
        booking.status == BookingStatus.pendingCheckIn;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    booking.id,
                    style: const TextStyle(
                      color: AppColors.navyDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  StatusBadge.fromStatus(booking.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  '${booking.customerName} • Phòng ${booking.roomId}',
                  '${booking.customerName} • Room ${booking.roomId}',
                ),
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr(
                  'CCCD: $cccdText • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)}',
                  'ID: $cccdText • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)}',
                ),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        if (canViewRev) ...[
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.formatVND(booking.totalAmount),
                style: const TextStyle(
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr(
                  'Cọc: ${CurrencyFormatter.formatVND(booking.paidAmount)}',
                  'Deposit: ${CurrencyFormatter.formatVND(booking.paidAmount)}',
                ),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (hasPendingDeposit)
                Text(
                  context.tr(
                    'Chờ duyệt ${CurrencyFormatter.formatVND(booking.depositAmount)}',
                    'Pending ${CurrencyFormatter.formatVND(booking.depositAmount)}',
                  ),
                  style: const TextStyle(
                    color: AppColors.warningDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
