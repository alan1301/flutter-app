import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Four detail sections for a booking: guest & CCCD, room & stay, add-ons, and payment summary.
class BookingDetailSections extends StatelessWidget {
  const BookingDetailSections({
    required this.booking,
    required this.paidAmount,
    required this.pendingDeposit,
    required this.hasPendingDeposit,
    super.key,
  });

  final BookingModel booking;
  final double paidAmount;
  final double pendingDeposit;
  final bool hasPendingDeposit;

  String _formatPaymentPlan(BuildContext context, String raw) {
    return switch (raw.trim().toUpperCase()) {
      'PAY_AT_HOTEL' => context.tr(
          'Không đặt cọc (Thanh toán tại khách sạn)',
          'No deposit (Pay at hotel)',
        ),
      'DEPOSIT_50' => context.tr('Đặt cọc 50%', '50% Deposit'),
      'PREPAID_100' =>
        context.tr('Thanh toán trước 100%', '100% Prepaid'),
      _ => raw.trim(),
    };
  }

  String _valueOrDash(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return '---';
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BookingDetailSectionCard(
          title: context.tr(
            '1. Thông Tin Khách Hàng & CCCD',
            '1. Guest Details & ID',
          ),
          icon: Icons.badge_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(
                label: context.tr('Khách hàng', 'Guest'),
                value: booking.customerName,
              ),
              _InfoRow(
                label: context.tr('Số điện thoại', 'Phone'),
                value: _valueOrDash(booking.phone),
              ),
              if (booking.dob != null && booking.dob!.trim().isNotEmpty)
                _InfoRow(
                  label: context.tr('Ngày sinh', 'Date of birth'),
                  value: DateFormatter.formatDate(booking.dob),
                ),
              _InfoRow(
                label: context.tr('Số CCCD / Hộ chiếu', 'ID / Passport No.'),
                value: _valueOrDash(booking.cccd),
              ),
              if (booking.cccdDate != null &&
                  booking.cccdDate!.trim().isNotEmpty)
                _InfoRow(
                  label: context.tr('Ngày cấp CCCD', 'Issue date'),
                  value: DateFormatter.formatDate(booking.cccdDate),
                ),
              if (booking.cccdPlace != null &&
                  booking.cccdPlace!.trim().isNotEmpty)
                _InfoRow(
                  label: context.tr('Nơi cấp CCCD', 'Issuing authority'),
                  value: booking.cccdPlace!.trim(),
                ),
              if (booking.hasCccdImages) ...[
                const SizedBox(height: 12),
                Text(
                  context.tr('Ảnh CCCD đã đính kèm', 'Attached ID Photos'),
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (booking.cccdFront != null &&
                        booking.cccdFront!.trim().isNotEmpty)
                      Expanded(
                        child: _CccdThumbnail(
                          label: context.tr('Mặt trước', 'Front'),
                          imageSource: booking.cccdFront!,
                        ),
                      ),
                    if (booking.cccdFront != null &&
                        booking.cccdFront!.trim().isNotEmpty &&
                        booking.cccdBack != null &&
                        booking.cccdBack!.trim().isNotEmpty)
                      const SizedBox(width: 10),
                    if (booking.cccdBack != null &&
                        booking.cccdBack!.trim().isNotEmpty)
                      Expanded(
                        child: _CccdThumbnail(
                          label: context.tr('Mặt sau', 'Back'),
                          imageSource: booking.cccdBack!,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        BookingDetailSectionCard(
          title: context.tr(
            '2. Phòng & Thời Gian Lưu Trú',
            '2. Room & Stay Dates',
          ),
          icon: Icons.king_bed_rounded,
          child: Column(
            children: [
              _InfoRow(
                label: context.tr('Phòng đặt', 'Room'),
                value: booking.roomName != null &&
                        booking.roomName!.trim().isNotEmpty
                    ? context.tr(
                        'Phòng ${booking.roomId} - ${booking.roomName!.trim()}',
                        'Room ${booking.roomId} - ${booking.roomName!.trim()}',
                      )
                    : context.tr(
                        'Phòng ${booking.roomId}',
                        'Room ${booking.roomId}',
                      ),
              ),
              _InfoRow(
                label: context.tr('Ngày nhận phòng', 'Check-in'),
                value: DateFormatter.formatDate(booking.checkIn),
              ),
              _InfoRow(
                label: context.tr('Ngày trả phòng', 'Check-out'),
                value: DateFormatter.formatDate(booking.checkOut),
              ),
              _InfoRow(
                label: context.tr('Số đêm lưu trú', 'Length of stay'),
                value: context.tr(
                  '${booking.nights} đêm',
                  '${booking.nights} ${booking.nights == 1 ? 'night' : 'nights'}',
                ),
              ),
              if (booking.guestCount != null)
                _InfoRow(
                  label: context.tr('Số khách lưu trú', 'Guests'),
                  value: context.tr(
                    '${booking.guestCount} khách',
                    '${booking.guestCount} ${booking.guestCount == 1 ? 'guest' : 'guests'}',
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BookingDetailSectionCard(
          title: context.tr(
            '3. Dịch Vụ Bổ Sung (Add-ons)',
            '3. Add-on Services',
          ),
          icon: Icons.room_service_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (booking.addons.isEmpty && booking.minibar <= 0)
                Text(
                  context.tr(
                    'Không đăng ký dịch vụ bổ sung.',
                    'No add-on services selected.',
                  ),
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 13.5,
                  ),
                )
              else ...[
                for (final addon in booking.addons)
                  _InfoRow(
                    label: AddonPrices.isPerNight(addon)
                        ? context.tr(
                            '$addon (${booking.nights} đêm)',
                            '${DomainL10n.addon(addon, isEn: true)} (${booking.nights} ${booking.nights == 1 ? 'night' : 'nights'})',
                          )
                        : DomainL10n.addon(addon, isEn: context.isEn),
                    value: CurrencyFormatter.formatVND(
                      AddonPrices.priceFor(addon, nights: booking.nights),
                    ),
                  ),
                if (booking.minibar > 0)
                  _InfoRow(
                    label: context.tr(
                      'Minibar / Phụ thu khác',
                      'Minibar / Extra charges',
                    ),
                    value: CurrencyFormatter.formatVND(booking.minibar),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        BookingDetailSectionCard(
          title: context.tr(
            '4. Tổng Kết Thanh Toán',
            '4. Payment Summary',
          ),
          icon: Icons.receipt_long_rounded,
          child: Column(
            children: [
              if (booking.paymentPlan != null &&
                  booking.paymentPlan!.trim().isNotEmpty)
                _InfoRow(
                  label: context.tr('Gói thanh toán', 'Payment plan'),
                  value: _formatPaymentPlan(context, booking.paymentPlan!),
                ),
              _InfoRow(
                label: context.tr('Hình thức đặt cọc', 'Deposit method'),
                value: booking.depositMethod?.trim().isNotEmpty == true
                    ? DomainL10n.paymentMethod(
                        booking.depositMethod!,
                        isEn: context.isEn,
                      )
                    : '---',
              ),
              _InfoRow(
                label: context.tr('Tiền cọc đăng ký', 'Required deposit'),
                value: CurrencyFormatter.formatVND(booking.depositAmount),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              _InfoRow(
                label: context.tr('Tổng tiền đơn', 'Booking total'),
                value: CurrencyFormatter.formatVND(booking.totalAmount),
                valueColor: AppColors.onSurface,
                isBold: true,
              ),
              _InfoRow(
                label: context.tr(
                  'Đã cọc (đã xác nhận)',
                  'Paid deposit (verified)',
                ),
                value: CurrencyFormatter.formatVND(paidAmount),
                valueColor: AppColors.statusAvailableText,
                isBold: true,
              ),
              if (hasPendingDeposit)
                _InfoRow(
                  label: context.tr(
                    'Chờ lễ tân duyệt cọc',
                    'Pending deposit approval',
                  ),
                  value: CurrencyFormatter.formatVND(pendingDeposit),
                  valueColor: AppColors.statusPendingText,
                  isBold: true,
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              _InfoRow(
                label: context.tr(
                  'Còn lại phải thanh toán',
                  'Remaining balance due',
                ),
                value: CurrencyFormatter.formatVND(booking.remainingAmount),
                valueColor: booking.remainingAmount > 0
                    ? AppColors.statusOccupiedText
                    : AppColors.statusAvailableText,
                isBold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Reusable section card container with icon header and divider.
class BookingDetailSectionCard extends StatelessWidget {
  const BookingDetailSectionCard({
    required this.title,
    required this.icon,
    required this.child,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.onSurfaceMuted,
                fontSize: 13,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? AppColors.onSurface,
                fontSize: isBold ? 14 : 13.5,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CccdThumbnail extends StatelessWidget {
  const _CccdThumbnail({
    required this.label,
    required this.imageSource,
  });

  final String label;
  final String imageSource;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceSubtle,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Base64ImageView(
            imageSource: imageSource,
            height: 88,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
      ],
    );
  }
}
