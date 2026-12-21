import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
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

  void _openFullscreenZoom(
    BuildContext context, {
    required String title,
    required String imageSource,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('cccd_zoom_close_btn'),
                      tooltip: 'Đóng ảnh phóng to',
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  key: const Key('cccd_interactive_viewer'),
                  minScale: 0.8,
                  maxScale: 5.0,
                  child: Center(
                    child: Base64ImageView(
                      imageSource: imageSource,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text(
                  'Chụm hai ngón tay để phóng to / thu nhỏ ảnh CCCD',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cccdNumber = _valOrDash(booking.cccd, fallback: 'CHƯA CẬP NHẬT');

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
                      const Text(
                        'Định Danh CCCD Khách Lưu Trú',
                        style: TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Đơn ${booking.id} • Phòng ${booking.roomId}',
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
                  tooltip: 'Đóng',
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
                          label: 'HỌ TÊN KHÁCH',
                          value: _valOrDash(booking.customerName),
                          isStrong: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _IdentityField(
                          label: 'SỐ CCCD / PASSPORT',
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
                          label: 'SỐ ĐIỆN THOẠI',
                          value: _valOrDash(booking.phone),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _IdentityField(
                          label: 'NGÀY SINH',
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
                          label: 'NGÀY CẤP',
                          value: DateFormatter.formatDate(
                            booking.cccdDate,
                            fallback: '---',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _IdentityField(
                          label: 'NƠI CẤP',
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
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.statusInfoText,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Đơn cũ chưa lưu ảnh lúc đặt — đang đối chiếu từ ảnh CCCD mới nhất trên hồ sơ khách.',
                        style: TextStyle(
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
            const Row(
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  size: 18,
                  color: AppColors.goldDark,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Ảnh Chụp Căn Cước Công Dân Đối Chiếu (Chạm để phóng to):',
                    style: TextStyle(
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
                  child: _CccdImageSlot(
                    key: const Key('cccd_front_card'),
                    label: 'Mặt trước',
                    imageSource: frontImg,
                    onTap: frontImg.isNotEmpty
                        ? () => _openFullscreenZoom(
                              context,
                              title: 'CCCD Mặt Trước • ${booking.customerName}',
                              imageSource: frontImg,
                            )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CccdImageSlot(
                    key: const Key('cccd_back_card'),
                    label: 'Mặt sau',
                    imageSource: backImg,
                    onTap: backImg.isNotEmpty
                        ? () => _openFullscreenZoom(
                              context,
                              title: 'CCCD Mặt Sau • ${booking.customerName}',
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
              label: 'Đã Kiểm Tra & Khớp Thông Tin',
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

class _CccdImageSlot extends StatelessWidget {
  const _CccdImageSlot({
    required this.label,
    required this.imageSource,
    super.key,
    this.onTap,
  });

  final String label;
  final String imageSource;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageSource.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        if (hasImage)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Container(
                  height: 144,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: Base64ImageView(
                    imageSource: imageSource,
                    width: double.infinity,
                    height: 144,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.navyDark.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.zoom_in_rounded,
                      color: AppColors.goldLight,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            height: 144,
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderColor),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.hide_image_outlined,
                  size: 28,
                  color: AppColors.textMuted.withValues(alpha: 0.8),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Chưa cập nhật ảnh CCCD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
