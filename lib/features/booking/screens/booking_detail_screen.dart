import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Full booking detail view displaying guest identity, room & stay dates,
/// add-ons, payment summary, VietQR deposit modal, and self-cancellation.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({
    required this.bookingId,
    this.initialBooking,
    super.key,
  });

  final String bookingId;
  final BookingModel? initialBooking;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ToastHelper.success(
      context,
      'Đã sao chép $label: $text',
      title: 'Đã sao chép',
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final isAuthenticated = ref.read(authProvider).isAuthenticated;
      final hasLoaded = ref.read(bookingsProvider).hasLoaded;
      if (isAuthenticated && !hasLoaded) {
        ref.read(bookingsProvider.notifier).loadBookings();
      }
    });
  }

  Future<void> _openVietQrSheet(
    BookingModel booking,
    double pendingDeposit,
  ) async {
    final transferContent = 'DAT COC ${booking.id}';
    final qrUrl = VietQrHelper.generateVietQrUrl(
      amount: pendingDeposit,
      content: transferContent,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.navyDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            key: const Key('booking_detail_vietqr_sheet'),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'MÃ CHUYỂN KHOẢN VIETQR',
                  style: TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Quét mã NAPAS 24/7 để hoàn tất tiền cọc cho đơn ${booking.id}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: 210,
                  height: 210,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.goldPrimary.withValues(alpha: 0.75),
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      key: const Key('booking_detail_vietqr_image'),
                      imageUrl: qrUrl,
                      fit: BoxFit.contain,
                      fadeInDuration: Duration.zero,
                      fadeOutDuration: Duration.zero,
                      placeholder: (_, _) => const Center(
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 84,
                          color: AppColors.navyDark,
                        ),
                      ),
                      errorWidget: (_, _, _) => const Center(
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 84,
                          color: AppColors.navyDark,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  CurrencyFormatter.formatVND(pendingDeposit),
                  style: const TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.navySidebar,
                    borderRadius: BorderRadius.circular(AppColors.radiusMd),
                    border: Border.all(
                      color: AppColors.goldPrimary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    children: [
                      _SheetBankRow(
                        label: 'Ngân hàng',
                        value: 'MB BANK (Quân Đội)',
                      ),
                      const SizedBox(height: 8),
                      _SheetBankRow(
                        label: 'Số tài khoản',
                        value: BankConfig.accountNo,
                        highlight: true,
                      ),
                      const SizedBox(height: 8),
                      _SheetBankRow(
                        label: 'Chủ tài khoản',
                        value: BankConfig.accountName,
                      ),
                      const SizedBox(height: 8),
                      _SheetBankRow(
                        label: 'Nội dung CK',
                        value: transferContent,
                        highlight: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: LuxuryButton(
                        key: const Key('detail_vietqr_copy_account_btn'),
                        label: 'Sao Chép STK',
                        icon: Icons.copy_rounded,
                        variant: LuxuryButtonVariant.outlineGold,
                        isSmall: true,
                        fullWidth: true,
                        onPressed: () =>
                            _copyText(BankConfig.accountNo, 'số tài khoản'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: LuxuryButton(
                        key: const Key('detail_vietqr_copy_content_btn'),
                        label: 'Sao Chép Nội Dung',
                        icon: Icons.content_copy_rounded,
                        variant: LuxuryButtonVariant.outlineGold,
                        isSmall: true,
                        fullWidth: true,
                        onPressed: () => _copyText(
                          transferContent,
                          'nội dung chuyển khoản',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LuxuryButton(
                  key: const Key('detail_vietqr_close_btn'),
                  label: 'Đóng',
                  variant: LuxuryButtonVariant.gold,
                  fullWidth: true,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmAndCancelBooking(BookingModel booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('cancel_booking_confirm_dialog'),
          title: const Text('Xác Nhận Hủy Đơn'),
          content: Text(
            'Quý khách có chắc chắn muốn hủy đơn đặt phòng ${booking.id} (Phòng ${booking.roomId})? Thao tác này không thể hoàn tác.',
          ),
          actions: [
            TextButton(
              key: const Key('cancel_dialog_dismiss_btn'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Quay lại'),
            ),
            ElevatedButton(
              key: const Key('cancel_dialog_confirm_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Xác nhận hủy'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final updated = await ref
        .read(bookingsProvider.notifier)
        .cancelMyBooking(booking.id);
    if (!mounted) return;

    if (updated != null) {
      ToastHelper.success(
        context,
        'Đã hủy đơn đặt phòng ${booking.id} thành công.',
        title: 'Đã hủy đơn',
      );
    } else {
      final errMsg = ref.read(bookingsProvider).errorMessage ??
          'Không thể hủy đơn đặt phòng lúc này.';
      ToastHelper.error(
        context,
        errMsg,
        title: 'Hủy đơn thất bại',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsState = ref.watch(bookingsProvider);
    final booking =
        bookingsState.findById(widget.bookingId) ?? widget.initialBooking;

    if (booking == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(title: const Text('CHI TIẾT ĐƠN ĐẶT PHÒNG')),
        body: Center(
          child: bookingsState.isLoading
              ? const CircularProgressIndicator(color: AppColors.goldPrimary)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 42,
                            color: AppColors.goldDark,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Không tìm thấy thông tin đơn đặt phòng',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.navyDark),
                          ),
                          const SizedBox(height: 16),
                          LuxuryButton(
                            label: 'Quay lại',
                            variant: LuxuryButtonVariant.outlineGold,
                            isSmall: true,
                            onPressed: () => context.pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      );
    }

    final pendingDeposit =
        (booking.depositAmount - booking.paidAmount).clamp(0.0, double.infinity);
    final showDepositWarning =
        booking.depositAmount > booking.paidAmount && booking.isPendingCheckIn;
    final canViewVietQr = booking.isPendingCheckIn &&
        booking.depositAmount > booking.paidAmount &&
        booking.depositMethod == PaymentMethod.vietQr;
    final isCancelling = bookingsState.isUpdating &&
        bookingsState.cancellingBookingId == booking.id;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(title: const Text('CHI TIẾT ĐƠN ĐẶT PHÒNG')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _buildHeroSummaryCard(
            context: context,
            booking: booking,
            showDepositWarning: showDepositWarning,
            pendingDeposit: pendingDeposit,
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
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
                  _InfoRow(label: 'Ngày sinh', value: booking.dob!.trim()),
                _InfoRow(
                  label: 'Số CCCD / Hộ chiếu',
                  value: _valueOrDash(booking.cccd),
                ),
                if (booking.cccdDate != null &&
                    booking.cccdDate!.trim().isNotEmpty)
                  _InfoRow(
                    label: 'Ngày cấp CCCD',
                    value: booking.cccdDate!.trim(),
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
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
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
          _buildSectionCard(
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
                _InfoRow(label: 'Ngày nhận phòng', value: booking.checkIn),
                _InfoRow(label: 'Ngày trả phòng', value: booking.checkOut),
                _InfoRow(
                  label: 'Số đêm lưu trú',
                  value: '${booking.nights} đêm',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionCard(
            title: '3. Dịch Vụ Bổ Sung (Add-ons)',
            icon: Icons.room_service_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (booking.addons.isEmpty && booking.minibar <= 0)
                  const Text(
                    'Không đăng ký dịch vụ bổ sung.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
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
          _buildSectionCard(
            title: '4. Tổng Kết Thanh Toán',
            icon: Icons.receipt_long_rounded,
            child: Column(
              children: [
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
                  valueColor: AppColors.navyDark,
                  isBold: true,
                ),
                _InfoRow(
                  label: 'Đã xác nhận thu',
                  value: CurrencyFormatter.formatVND(booking.paidAmount),
                  valueColor: AppColors.successDark,
                  isBold: true,
                ),
                if (showDepositWarning)
                  _InfoRow(
                    label: 'Chờ lễ tân duyệt cọc',
                    value: CurrencyFormatter.formatVND(pendingDeposit),
                    valueColor: AppColors.warningDark,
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
                      ? AppColors.dangerDark
                      : AppColors.successDark,
                  isBold: true,
                ),
              ],
            ),
          ),
          if (booking.isPendingCheckIn) ...[
            const SizedBox(height: 22),
            if (canViewVietQr) ...[
              LuxuryButton(
                key: const Key('booking_detail_view_vietqr_btn'),
                label: 'Xem lại mã VietQR',
                icon: Icons.qr_code_2_rounded,
                variant: LuxuryButtonVariant.gold,
                fullWidth: true,
                onPressed: isCancelling
                    ? null
                    : () => _openVietQrSheet(booking, pendingDeposit),
              ),
              const SizedBox(height: 12),
            ],
            LuxuryButton(
              key: const Key('booking_detail_cancel_btn'),
              label: 'Hủy Đơn Đặt Phòng',
              icon: Icons.cancel_outlined,
              variant: LuxuryButtonVariant.danger,
              isLoading: isCancelling,
              fullWidth: true,
              onPressed: () => _confirmAndCancelBooking(booking),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroSummaryCard({
    required BuildContext context,
    required BookingModel booking,
    required bool showDepositWarning,
    required double pendingDeposit,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyDark, AppColors.navyCard],
        ),
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        border: Border.all(
          color: AppColors.goldPrimary.withValues(alpha: 0.45),
        ),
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
                    const Text(
                      'MÃ ĐƠN ĐẶT PHÒNG',
                      style: TextStyle(
                        color: AppColors.goldPrimary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.id,
                      key: const Key('booking_detail_id_text'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge.fromStatus(booking.status),
            ],
          ),
          if (booking.createdAt != null &&
              booking.createdAt!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Ngày tạo đơn: ${booking.createdAt!.trim()}',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
              ),
            ),
          ],
          if (showDepositWarning) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 17,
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
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: AppColors.goldDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.navyDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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

  String _valueOrDash(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return '---';
    }
    return trimmed;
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
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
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
                color: valueColor ?? AppColors.navyDark,
                fontSize: isBold ? 14.5 : 13.5,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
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
            color: AppColors.textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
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

class _SheetBankRow extends StatelessWidget {
  const _SheetBankRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: highlight ? AppColors.goldLight : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
