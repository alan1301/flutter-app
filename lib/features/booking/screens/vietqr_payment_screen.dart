import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

/// VietQR NAPAS 24/7 deposit payment screen matching `QrPaymentModal.jsx`,
/// featuring Architectural Light Luxury layout, 10-minute hold countdown TTL,
/// `confirmBookingPayment` Saga confirmation, and `cancelHeldBooking`.
class VietQrPaymentScreen extends ConsumerStatefulWidget {
  const VietQrPaymentScreen({
    required this.pending,
    super.key,
  });

  final PendingVietQrBooking pending;

  @override
  ConsumerState<VietQrPaymentScreen> createState() =>
      _VietQrPaymentScreenState();
}

class _VietQrPaymentScreenState extends ConsumerState<VietQrPaymentScreen> {
  static const int _defaultHoldDurationMs = 10 * 60 * 1000;
  static const int _warningThresholdMs = 2 * 60 * 1000;

  bool _isSubmitting = false;
  bool _isCancelling = false;
  Timer? _countdownTimer;
  int? _remainingMs;
  late final int _totalDurationMs;

  BookingModel get _booking => widget.pending.booking;
  String get _transferContent =>
      VietQrHelper.normalizeContent('DAT COC ${_booking.id}');

  @override
  void initState() {
    super.initState();
    final expiresAt = _booking.holdExpiresAt;
    if (expiresAt != null) {
      final createdMs = _booking.createdAtInstant?.millisecondsSinceEpoch;
      final expMs = expiresAt.millisecondsSinceEpoch;
      if (createdMs != null && expMs > createdMs) {
        _totalDurationMs = expMs - createdMs;
      } else {
        _totalDurationMs = _defaultHoldDurationMs;
      }
      _updateRemainingMs();
      _countdownTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _updateRemainingMs(),
      );
    } else {
      _totalDurationMs = _defaultHoldDurationMs;
    }
  }

  void _updateRemainingMs() {
    final expiresAt = _booking.holdExpiresAt;
    if (expiresAt == null || !mounted) return;
    final diff = expiresAt.millisecondsSinceEpoch -
        DateTime.now().toUtc().millisecondsSinceEpoch;
    setState(() {
      _remainingMs = math.max(0, diff);
    });
    if (diff <= 0) {
      _countdownTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  bool get _hasCountdown => _booking.holdExpiresAt != null;
  bool get _isExpired => _hasCountdown && (_remainingMs ?? 0) <= 0;
  bool get _isWarning =>
      _hasCountdown && !_isExpired && (_remainingMs ?? 0) <= _warningThresholdMs;

  String _formatCountdown(int ms) {
    final totalSec = math.max(0, (ms / 1000).ceil());
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ToastHelper.success(
      context,
      'Đã sao chép $label: $text',
      title: 'Đã sao chép',
    );
  }

  Future<void> _confirmQrPaid() async {
    if (_isSubmitting || _isCancelling || _isExpired) return;
    setState(() => _isSubmitting = true);

    try {
      final now = DateTime.now();
      final depositAmount = _booking.depositAmount;
      final txPayload = <String, dynamic>{
        'customerName': _booking.customerName,
        'type': 'Đặt cọc phòng (${CurrencyFormatter.formatVND(depositAmount)})',
        'method': PaymentMethod.vietQr,
        'amount': depositAmount,
        'date': DateFormat('dd/MM/yyyy HH:mm').format(now),
        'year': now.year,
        'month': now.month,
      };

      final result = await ref
          .read(bookingsProvider.notifier)
          .confirmVietQrPayment(_booking.id, txPayload);
      if (!mounted) return;

      if (result == null) {
        final errMsg = ref.read(bookingsProvider).errorMessage ??
            'Không thể xác nhận thanh toán VietQR.';
        ToastHelper.error(
          context,
          errMsg,
          title: 'Không thể xác nhận thanh toán',
        );
        return;
      }

      ToastHelper.info(
        context,
        'Đặt phòng ${result.booking.id} thành công! Đã ghi nhận chuyển khoản ${CurrencyFormatter.formatVND(depositAmount)} qua VietQR (đang chờ lễ tân xác nhận).',
        title: 'Chờ lễ tân xác nhận',
      );
      context.go(AppRoutes.myBookings);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _cancelHold() async {
    if (_isSubmitting || _isCancelling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận hủy giữ chỗ'),
        content: Text(
          'Bạn có chắc chắn muốn hủy giữ chỗ đơn ${_booking.id} và mở lại phòng cho khách khác?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            key: const Key('confirm_cancel_hold_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusOccupiedText,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Hủy giữ chỗ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isCancelling = true);
    try {
      final cancelled = await ref
          .read(bookingsProvider.notifier)
          .cancelHeldBooking(_booking.id);
      if (!mounted) return;
      if (cancelled != null) {
        ToastHelper.info(
          context,
          'Đã hủy giữ chỗ đơn ${_booking.id} và mở lại phòng.',
          title: 'Đã hủy giữ chỗ',
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.explore);
        }
      } else {
        final errMsg = ref.read(bookingsProvider).errorMessage ??
            'Không thể hủy giữ chỗ lúc này.';
        ToastHelper.error(context, errMsg, title: 'Thao tác thất bại');
      }
    } finally {
      if (mounted) {
        setState(() => _isCancelling = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    final room = widget.pending.room;
    final depositAmount = booking.depositAmount;
    final qrUrl = VietQrHelper.generateVietQrUrl(
      amount: depositAmount,
      content: _transferContent,
    );

    final countdownLabel =
        _hasCountdown ? _formatCountdown(_remainingMs ?? 0) : null;
    final progress = _hasCountdown && _totalDurationMs > 0
        ? ((_remainingMs ?? 0) / _totalDurationMs).clamp(0.0, 1.0)
        : 1.0;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('THANH TOÁN VIETQR'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            children: [
              if (_hasCountdown) ...[
                _buildHoldBanner(
                  countdownLabel: countdownLabel!,
                  progress: progress,
                ),
                const SizedBox(height: 14),
              ],
              Text(
                'Vui lòng mở ứng dụng ngân hàng bất kỳ để quét mã thanh toán tiền cọc cho ${room.name} (Phòng ${room.id}):',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.onSurfaceMuted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusCard),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusFull),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'CỔNG THANH TOÁN CHUẨN NAPAS 24/7',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: _isExpired ? 0.35 : 1.0,
                      child: Container(
                        width: 224,
                        height: 224,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusCard),
                          border: Border.all(
                            color: _isExpired
                                ? AppColors.hairline
                                : AppColors.primaryBorder,
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            key: const Key('vietqr_qr_image'),
                            imageUrl: qrUrl,
                            fit: BoxFit.contain,
                            fadeInDuration: Duration.zero,
                            fadeOutDuration: Duration.zero,
                            placeholder: (context, url) => const Center(
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                size: 92,
                                color: AppColors.onSurface,
                              ),
                            ),
                            errorWidget: (context, url, error) => const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 92,
                                  color: AppColors.onSurface,
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'VietQR MB Bank',
                                  style: TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      CurrencyFormatter.formatVND(depositAmount),
                      key: const Key('vietqr_amount_text'),
                      style: AppTheme.monoStyle(
                        fontSize: 25,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Nội dung: $_transferContent (${booking.customerName})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.onSurfaceMuted,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusControl),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: const Column(
                        children: [
                          _BankDetailRow(
                            label: 'Ngân hàng thụ hưởng',
                            value: 'MB BANK (Quân Đội)',
                          ),
                          SizedBox(height: 10),
                          _BankDetailRow(
                            label: 'Số tài khoản khách sạn',
                            value: BankConfig.accountNo,
                            highlightValue: true,
                          ),
                          SizedBox(height: 10),
                          _BankDetailRow(
                            label: 'Tên người thụ hưởng',
                            value: BankConfig.accountName,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusControl),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: _BankDetailRow(
                        label: 'Cú pháp chuyển khoản',
                        value: _transferContent,
                        highlightValue: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: LuxuryButton(
                            key: const Key('vietqr_copy_account_btn'),
                            label: 'Sao Chép STK',
                            icon: Icons.copy_rounded,
                            variant: LuxuryButtonVariant.outlineGold,
                            isSmall: true,
                            fullWidth: true,
                            onPressed: _isSubmitting || _isExpired
                                ? null
                                : () => _copyText(
                                      BankConfig.accountNo,
                                      'số tài khoản',
                                    ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: LuxuryButton(
                            key: const Key('vietqr_copy_content_btn'),
                            label: 'Sao Chép Nội Dung',
                            icon: Icons.content_copy_rounded,
                            variant: LuxuryButtonVariant.outlineGold,
                            isSmall: true,
                            fullWidth: true,
                            onPressed: _isSubmitting || _isExpired
                                ? null
                                : () => _copyText(
                                      _transferContent,
                                      'nội dung chuyển khoản',
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_isExpired)
                LuxuryButton(
                  key: const Key('vietqr_expired_close_btn'),
                  label: 'Đóng & Chọn Lại Phòng',
                  icon: Icons.arrow_back_rounded,
                  variant: LuxuryButtonVariant.dark,
                  fullWidth: true,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.explore);
                    }
                  },
                )
              else ...[
                LuxuryButton(
                  key: const Key('vietqr_confirm_paid_btn'),
                  label: 'Tôi Đã Chuyển Khoản Xong',
                  icon: Icons.check_circle_rounded,
                  variant: LuxuryButtonVariant.gold,
                  isLoading: _isSubmitting,
                  fullWidth: true,
                  onPressed: _confirmQrPaid,
                ),
                const SizedBox(height: 10),
                LuxuryButton(
                  key: const Key('vietqr_cancel_hold_btn'),
                  label: 'Hủy giữ chỗ',
                  icon: Icons.cancel_outlined,
                  variant: LuxuryButtonVariant.danger,
                  isLoading: _isCancelling,
                  isSmall: true,
                  fullWidth: true,
                  onPressed: _isSubmitting ? null : _cancelHold,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHoldBanner({
    required String countdownLabel,
    required double progress,
  }) {
    final isDanger = _isExpired || _isWarning;
    final bgColor =
        isDanger ? AppColors.statusOccupiedBg : AppColors.primarySoft;
    final borderColor =
        isDanger ? const Color(0xFFFCA5A5) : AppColors.primaryBorder;
    final textColor =
        isDanger ? AppColors.statusOccupiedText : AppColors.primary;

    return Container(
      key: const Key('vietqr_hold_countdown_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppColors.radiusControl),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isExpired
                    ? Icons.timer_off_rounded
                    : Icons.hourglass_bottom_rounded,
                size: 18,
                color: textColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isExpired
                      ? 'Đã hết thời gian giữ chỗ — phòng đã tự động mở lại cho khách khác.'
                      : 'Đang giữ chỗ phòng cho bạn · Hoàn tất trong:',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!_isExpired)
                Text(
                  countdownLabel,
                  style: AppTheme.monoStyle(
                    fontSize: 15,
                    color: textColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (!_isExpired) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.7),
                valueColor: AlwaysStoppedAnimation<Color>(textColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BankDetailRow extends StatelessWidget {
  const _BankDetailRow({
    required this.label,
    required this.value,
    this.highlightValue = false,
  });

  final String label;
  final String value;
  final bool highlightValue;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTheme.monoStyle(
              fontSize: 13,
              color: highlightValue ? AppColors.primary : AppColors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
