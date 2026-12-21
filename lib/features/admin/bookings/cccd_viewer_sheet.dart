import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/admin/bookings/widgets/cccd_image_slot.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Opens a bottom sheet showing guest identity info & zoomable front/back CCCD images.
Future<void> showCccdViewerSheet(
  BuildContext context,
  BookingModel booking, {
  List<BookingModel> allBookings = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => CccdViewerSheet(
      booking: booking,
      allBookings: allBookings,
    ),
  );
}

/// Admin CCCD verification modal sheet displaying front and back ID images.
class CccdViewerSheet extends StatelessWidget {
  const CccdViewerSheet({
    required this.booking,
    this.allBookings = const [],
    super.key,
  });

  final BookingModel booking;
  final List<BookingModel> allBookings;

  String _valOrDash(String? raw, {String fallback = '---'}) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : fallback;
  }

  @override
  Widget build(BuildContext context) {
    final cccdNumber = _valOrDash(
      booking.cccd,
      fallback: context.tr('CHƯA CẬP NHẬT', 'NOT PROVIDED'),
    );

    BookingModel? fallbackBooking;
    for (final other in allBookings) {
      if (other.id == booking.id) continue;
      if (!other.hasCccdImages) continue;
      final sameUser = booking.userId != null &&
          booking.userId!.isNotEmpty &&
          other.userId == booking.userId;
      final sameCccd = booking.cccd != null &&
          booking.cccd!.trim().isNotEmpty &&
          other.cccd?.trim() == booking.cccd!.trim();
      if (sameUser || sameCccd) {
        fallbackBooking = other;
        break;
      }
    }

    final rawFront = booking.cccdFront?.trim() ?? '';
    final rawBack = booking.cccdBack?.trim() ?? '';
    final frontImg = rawFront.isNotEmpty
        ? rawFront
        : ((booking.profileCccdFront?.trim().isNotEmpty == true)
            ? booking.profileCccdFront!.trim()
            : (fallbackBooking?.cccdFront?.trim() ?? ''));
    final backImg = rawBack.isNotEmpty
        ? rawBack
        : ((booking.profileCccdBack?.trim().isNotEmpty == true)
            ? booking.profileCccdBack!.trim()
            : (fallbackBooking?.cccdBack?.trim() ?? ''));
    final usedFallback = (rawFront.isEmpty && frontImg.isNotEmpty) ||
        (rawBack.isEmpty && backImg.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.navyDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.goldPrimary.withValues(alpha: 0.6),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.badge_rounded,
                    color: AppColors.goldPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'Định Danh CCCD Khách Lưu Trú',
                          'Guest ID Verification',
                        ),
                        style: const TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        context.tr(
                          'Đơn ${booking.id} • Phòng ${booking.roomId}',
                          'Booking ${booking.id} • Room ${booking.roomId}',
                        ),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Đóng', 'Close'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(AppColors.radiusMd),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _IdentityField(
                          label: context.tr('HỌ TÊN KHÁCH', 'GUEST NAME'),
                          value: _valOrDash(booking.customerName),
                          isStrong: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _IdentityField(
                          label: context.tr(
                            'SỐ CCCD / PASSPORT',
                            'ID / PASSPORT NO.',
                          ),
                          value: cccdNumber,
                          valueColor: AppColors.goldDark,
                          isStrong: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _IdentityField(
                          label: context.tr('SỐ ĐIỆN THOẠI', 'PHONE'),
                          value: _valOrDash(booking.phone),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _IdentityField(
                          label: context.tr('NGÀY SINH', 'DATE OF BIRTH'),
                          value: DateFormatter.formatDate(
                            booking.dob,
                            fallback: '---',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _IdentityField(
                          label: context.tr('NGÀY CẤP', 'ISSUE DATE'),
                          value: DateFormatter.formatDate(
                            booking.cccdDate,
                            fallback: '---',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _IdentityField(
                          label: context.tr('NƠI CẤP', 'ISSUED BY'),
                          value: _valOrDash(booking.cccdPlace),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (usedFallback) ...[
              Container(
                key: const Key('cccd_profile_fallback_banner'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.statusInfoBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.statusInfoText.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.statusInfoText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr(
                          'Đơn cũ chưa lưu ảnh lúc đặt — đang đối chiếu từ ảnh CCCD mới nhất trên hồ sơ khách.',
                          'This older booking has no attached snapshot — showing the latest ID photo from the guest profile.',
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
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  size: 18,
                  color: AppColors.goldDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr(
                      'Ảnh Chụp Căn Cước Công Dân Đối Chiếu (Chạm để phóng to):',
                      'ID Photos for Verification (Tap to zoom):',
                    ),
                    style: const TextStyle(
                      color: AppColors.navyDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: CccdImageSlot(
                    key: const Key('cccd_front_card'),
                    label: context.tr('Mặt trước', 'Front'),
                    imageSource: frontImg,
                    onTap: frontImg.isNotEmpty
                        ? () => showCccdFullscreenZoom(
                              context,
                              title: context.tr(
                                'CCCD Mặt Trước • ${booking.customerName}',
                                'ID Front • ${booking.customerName}',
                              ),
                              imageSource: frontImg,
                            )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CccdImageSlot(
                    key: const Key('cccd_back_card'),
                    label: context.tr('Mặt sau', 'Back'),
                    imageSource: backImg,
                    onTap: backImg.isNotEmpty
                        ? () => showCccdFullscreenZoom(
                              context,
                              title: context.tr(
                                'CCCD Mặt Sau • ${booking.customerName}',
                                'ID Back • ${booking.customerName}',
                              ),
                              imageSource: backImg,
                            )
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LuxuryButton(
              key: const Key('cccd_verified_close_btn'),
              label: context.tr(
                'Đã Kiểm Tra & Khớp Thông Tin',
                'Verified & Match Confirmed',
              ),
              icon: Icons.check_circle_rounded,
              variant: LuxuryButtonVariant.gold,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityField extends StatelessWidget {
  const _IdentityField({
    required this.label,
    required this.value,
    this.valueColor,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? AppColors.navyDark,
            fontSize: isStrong ? 14 : 13,
            fontWeight: isStrong ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
