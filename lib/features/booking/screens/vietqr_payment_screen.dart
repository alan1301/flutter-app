import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

/// VietQR NAPAS 24/7 deposit payment screen matching `QrPaymentModal` in `ModalsView.jsx`.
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
  bool _isSubmitting = false;
  BookingModel? _createdBooking;

  String get _transferContent => 'DAT COC ${widget.pending.booking.id}';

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
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final bookingsRepo = ref.read(bookingsRepositoryProvider);
      final savedBooking = _createdBooking ??
          await bookingsRepo.createBooking(widget.pending.booking);
      _createdBooking = savedBooking;

      final now = DateTime.now();
      final depositAmount = savedBooking.depositAmount > 0
          ? savedBooking.depositAmount
          : widget.pending.booking.depositAmount;

      final transaction = TransactionModel(
        id: generateUniqueBookingCode('TX-'),
        bookingId: savedBooking.id,
        customerName: savedBooking.customerName,
        type: 'Đặt cọc phòng (${CurrencyFormatter.formatVND(depositAmount)})',
        method: PaymentMethod.vietQr,
        amount: depositAmount,
        date: DateFormat('dd/MM/yyyy HH:mm').format(now),
        year: now.year,
        month: now.month,
        staff: 'Cổng Online VietQR',
        status: TransactionStatus.pendingConfirmation,
        createdAtInstant: now.toUtc(),
      );

      await bookingsRepo.createTransaction(transaction);
      await Future.wait([
        ref.read(roomsProvider.notifier).refresh(),
        ref.read(bookingsProvider.notifier).refresh(),
      ]);
      if (!mounted) return;

      ToastHelper.info(
        context,
        'Đặt phòng ${savedBooking.id} thành công! Đã ghi nhận chuyển khoản ${CurrencyFormatter.formatVND(depositAmount)} qua VietQR (đang chờ lễ tân xác nhận).',
        title: 'Chờ lễ tân xác nhận',
      );
      context.go(AppRoutes.myBookings);
    } on ApiException catch (e) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        e.message,
        title: 'Không thể xác nhận thanh toán',
      );
    } catch (_) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        'Có lỗi xảy ra khi ghi nhận thanh toán VietQR. Vui lòng thử lại.',
        title: 'Lỗi hệ thống',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.pending.booking;
    final room = widget.pending.room;
    final depositAmount = booking.depositAmount;
    final qrUrl = VietQrHelper.generateVietQrUrl(
      amount: depositAmount,
      content: _transferContent,
    );

    return Scaffold(
      backgroundColor: AppColors.navyDark,
      appBar: AppBar(
        backgroundColor: AppColors.navySidebar,
        title: const Text('THANH TOÁN VIETQR'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            children: [
              Text(
                'Vui lòng mở ứng dụng ngân hàng bất kỳ để quét mã thanh toán tiền cọc cho ${room.name} (Phòng ${room.id}):',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.navyCard,
                  borderRadius: BorderRadius.circular(AppColors.radiusLg),
                  border: Border.all(
                    color: AppColors.goldPrimary,
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.goldPrimary.withValues(alpha: 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldPrimary.withValues(alpha: 0.14),
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusFull),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 15,
                            color: AppColors.goldLight,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'CỔNG THANH TOÁN CHUẨN NAPAS 24/7',
                            style: TextStyle(
                              color: AppColors.goldLight,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: 228,
                      height: 228,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.7),
                          width: 2,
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
                              color: AppColors.navyDark,
                            ),
                          ),
                          errorWidget: (context, url, error) => const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                size: 92,
                                color: AppColors.navyDark,
                              ),
                              SizedBox(height: 6),
                              Text(
                                'VietQR MB Bank',
                                style: TextStyle(
                                  color: AppColors.navyDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      CurrencyFormatter.formatVND(depositAmount),
                      key: const Key('vietqr_amount_text'),
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Nội dung: $_transferContent (${booking.customerName})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.navySidebar,
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusMd),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.35),
                        ),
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
                        color: AppColors.navySidebar,
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusMd),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.35),
                        ),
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
                            onPressed: _isSubmitting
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
                            onPressed: _isSubmitting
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
              TextButton(
                onPressed: _isSubmitting ? null : () => context.pop(),
                child: const Text(
                  'Quay lại chỉnh sửa thông tin đặt phòng',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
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
              color: AppColors.textMuted,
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
            style: TextStyle(
              color: highlightValue ? AppColors.goldLight : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
