import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Full booking detail view in Architectural Light Luxury displaying guest identity,
/// room & stay dates, hold expiry countdown/resume QR, add-ons, payment summary, and cancellation.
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

  void _openHoldQrFlow(BookingModel booking) {
    final room = ref.read(roomsProvider).findById(booking.roomId) ??
        RoomModel(
          id: booking.roomId,
          name: booking.roomName ?? 'Phòng ${booking.roomId}',
          type: 'Standard',
          price: booking.totalAmount,
        );
    context.push(
      AppRoutes.vietQrPayment,
      extra: PendingVietQrBooking(booking: booking, room: room),
    );
  }

  Future<void> _openVietQrSheet(
    BookingModel booking,
    double pendingDeposit,
  ) async {
    final transferContent =
        VietQrHelper.normalizeContent('DAT COC ${booking.id}');
    final qrUrl = VietQrHelper.generateVietQrUrl(
      amount: pendingDeposit,
      content: transferContent,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                    color: AppColors.hairline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'MÃ CHUYỂN KHOẢN VIETQR',
                  style: AppTheme.monoStyle(
                    fontSize: 12.5,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Quét mã NAPAS 24/7 để hoàn tất tiền cọc cho đơn ${booking.id}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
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
                      color: AppColors.primaryBorder,
                      width: 1.5,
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
                          color: AppColors.onSurface,
                        ),
                      ),
                      errorWidget: (_, _, _) => const Center(
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 84,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  CurrencyFormatter.formatVND(pendingDeposit),
                  style: AppTheme.monoStyle(
                    fontSize: 24,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius:
                        BorderRadius.circular(AppColors.radiusControl),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    children: [
                      const _SheetBankRow(
                        label: 'Ngân hàng',
                        value: 'MB BANK (Quân Đội)',
                      ),
                      const SizedBox(height: 8),
                      const _SheetBankRow(
                        label: 'Số tài khoản',
                        value: BankConfig.accountNo,
                        highlight: true,
                      ),
                      const SizedBox(height: 8),
                      const _SheetBankRow(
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
    final isHold = booking.isHolding;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('cancel_booking_confirm_dialog'),
          title: Text(isHold ? 'Xác Nhận Hủy Giữ Chỗ' : 'Xác Nhận Hủy Đơn'),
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
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: const Text('CHI TIẾT ĐƠN ĐẶT PHÒNG')),
        body: Center(
          child: bookingsState.isLoading
              ? const CircularProgressIndicator(color: AppColors.primary)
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
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Không tìm thấy thông tin đơn đặt phòng',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.onSurface),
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

    final paidAmount = booking.paidAmount < 0 ? 0.0 : booking.paidAmount;
    final pendingDeposit =
        (booking.depositAmount - paidAmount).clamp(0.0, double.infinity);
    final isTerminal =
        booking.isCancelled || booking.isExpiredHold || booking.isCompleted;
    final hasPendingDeposit = booking.depositAmount > paidAmount && !isTerminal;
    final showDepositWarning =
        booking.depositAmount > paidAmount && booking.isPendingCheckIn;
    final canViewVietQr =
        (booking.isPendingCheckIn || booking.isPendingPaymentVerification) &&
            booking.depositAmount > paidAmount &&
            booking.depositMethod == PaymentMethod.vietQr;
    final canCancel = booking.isHolding ||
        booking.isPendingPaymentVerification ||
        booking.isPendingCheckIn;
    final isCancelling = bookingsState.isUpdating &&
        bookingsState.cancellingBookingId == booking.id;

    return Scaffold(
      backgroundColor: AppColors.canvas,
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
          _buildSectionCard(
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
          if (booking.isHolding) ...[
            const SizedBox(height: 22),
            LuxuryButton(
              key: const Key('booking_detail_resume_qr_btn'),
              label: 'Quét QR ngay để giữ phòng',
              icon: Icons.qr_code_2_rounded,
              variant: LuxuryButtonVariant.gold,
              fullWidth: true,
              onPressed: isCancelling ? null : () => _openHoldQrFlow(booking),
            ),
            const SizedBox(height: 12),
          ] else if (canViewVietQr) ...[
            const SizedBox(height: 22),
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
          ] else if (canCancel) ...[
            const SizedBox(height: 22),
          ],
          if (canCancel)
            LuxuryButton(
              key: const Key('booking_detail_cancel_btn'),
              label: booking.isHolding ? 'Hủy Giữ Chỗ' : 'Hủy Đơn Đặt Phòng',
              icon: Icons.cancel_outlined,
              variant: LuxuryButtonVariant.danger,
              isLoading: isCancelling,
              fullWidth: true,
              onPressed: () => _confirmAndCancelBooking(booking),
            ),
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
                      'MÃ ĐƠN ĐẶT PHÒNG',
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
              'Ngày tạo đơn: ${DateFormatter.formatDateTimeString(booking.createdAt)}',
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
                      'Giữ chỗ đến ${DateFormatter.formatDateTime(booking.holdExpiresAt)}. Vui lòng hoàn tất chuyển khoản VietQR.',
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
                'Lý do: ${booking.cancelReason!.trim()}',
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
                        const Text(
                          'Đang chờ lễ tân xác nhận chuyển khoản VietQR.',
                          style: TextStyle(
                            color: AppColors.statusPendingText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (pendingDeposit > 0) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Chờ lễ tân duyệt cọc: ${CurrencyFormatter.formatVND(pendingDeposit)}',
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
                      'Chờ lễ tân duyệt cọc: ${CurrencyFormatter.formatVND(pendingDeposit)}',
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
            color: AppColors.onSurfaceMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTheme.monoStyle(
              fontSize: 13,
              color: highlight ? AppColors.primary : AppColors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
