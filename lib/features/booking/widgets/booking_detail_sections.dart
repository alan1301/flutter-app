import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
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

  String _formatPaymentPlan(String raw) {
    return switch (raw.trim().toUpperCase()) {
      'PAY_AT_HOTEL' => 'Không đặt cọc (Thanh toán tại khách sạn)',
      'DEPOSIT_50' => 'Đặt cọc 50%',
      'PREPAID_100' => 'Thanh toán trước 100%',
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
          title: '1. Thông Tin Khách Hàng & CCCD',
          icon: Icons.badge_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(label: 'Khách hàng', value: booking.customerName),
              _InfoRow(
                label: 'Số điện thoại',
                value: _valueOrDash(booking.phone),
              ),
              if (booking.dob != null && booking.dob!.trim().isNotEmpty)
                _InfoRow(
                  label: 'Ngày sinh',
                  value: DateFormatter.formatDate(booking.dob),
                ),
              _InfoRow(
                label: 'Số CCCD / Hộ chiếu',
                value: _valueOrDash(booking.cccd),
              ),
              if (booking.cccdDate != null &&
                  booking.cccdDate!.trim().isNotEmpty)
                _InfoRow(
                  label: 'Ngày cấp CCCD',
                  value: DateFormatter.formatDate(booking.cccdDate),
                ),
              if (booking.cccdPlace != null &&
                  booking.cccdPlace!.trim().isNotEmpty)
                _InfoRow(
                  label: 'Nơi cấp CCCD',
                  value: booking.cccdPlace!.trim(),
                ),
              if (booking.hasCccdImages) ...[
                const SizedBox(height: 12),
                const Text(
                  'Ảnh CCCD đã đính kèm',
                  style: TextStyle(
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
                          label: 'Mặt trước',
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
                          label: 'Mặt sau',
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
          title: '2. Phòng & Thời Gian Lưu Trú',
          icon: Icons.king_bed_rounded,
          child: Column(
            children: [
              _InfoRow(
                label: 'Phòng đặt',
                value: booking.roomName != null &&
                        booking.roomName!.trim().isNotEmpty
                    ? 'Phòng ${booking.roomId} - ${booking.roomName!.trim()}'
                    : 'Phòng ${booking.roomId}',
              ),
              _InfoRow(
                label: 'Ngày nhận phòng',
                value: DateFormatter.formatDate(booking.checkIn),
              ),
              _InfoRow(
                label: 'Ngày trả phòng',
                value: DateFormatter.formatDate(booking.checkOut),
              ),
              _InfoRow(
                label: 'Số đêm lưu trú',
                value: '${booking.nights} đêm',
              ),
              if (booking.guestCount != null)
                _InfoRow(
                  label: 'Số khách lưu trú',
                  value: '${booking.guestCount} khách',
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BookingDetailSectionCard(
          title: '3. Dịch Vụ Bổ Sung (Add-ons)',
          icon: Icons.room_service_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (booking.addons.isEmpty && booking.minibar <= 0)
                const Text(
                  'Không đăng ký dịch vụ bổ sung.',
                  style: TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 13.5,
                  ),
                )
              else ...[
                for (final addon in booking.addons)
                  _InfoRow(
                    label: AddonPrices.isPerNight(addon)
                        ? '$addon (${booking.nights} đêm)'
                        : addon,
                    value: CurrencyFormatter.formatVND(
                      AddonPrices.priceFor(addon, nights: booking.nights),
                    ),
                  ),
                if (booking.minibar > 0)
                  _InfoRow(
                    label: 'Minibar / Phụ thu khác',
                    value: CurrencyFormatter.formatVND(booking.minibar),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        BookingDetailSectionCard(
          title: '4. Tổng Kết Thanh Toán',
          icon: Icons.receipt_long_rounded,
          child: Column(
            children: [
              if (booking.paymentPlan != null &&
                  booking.paymentPlan!.trim().isNotEmpty)
                _InfoRow(
                  label: 'Gói thanh toán',
                  value: _formatPaymentPlan(booking.paymentPlan!),
                ),
              _InfoRow(
                label: 'Hình thức đặt cọc',
                value: _valueOrDash(booking.depositMethod),
              ),
              _InfoRow(
                label: 'Tiền cọc đăng ký',
                value: CurrencyFormatter.formatVND(booking.depositAmount),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              _InfoRow(
                label: 'Tổng tiền đơn',
                value: CurrencyFormatter.formatVND(booking.totalAmount),
                valueColor: AppColors.onSurface,
                isBold: true,
              ),
              _InfoRow(
                label: 'Đã cọc (đã xác nhận)',
                value: CurrencyFormatter.formatVND(paidAmount),
                valueColor: AppColors.statusAvailableText,
                isBold: true,
              ),
              if (hasPendingDeposit)
                _InfoRow(
                  label: 'Chờ lễ tân duyệt cọc',
                  value: CurrencyFormatter.formatVND(pendingDeposit),
                  valueColor: AppColors.statusPendingText,
                  isBold: true,
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              _InfoRow(
                label: 'Còn lại phải thanh toán',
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
