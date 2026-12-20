import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

/// Single itemized charge line in [CheckoutBillSummary].
@immutable
class CheckoutAddonLine {
  const CheckoutAddonLine({
    required this.name,
    required this.detail,
    required this.lineTotal,
  });

  final String name;
  final String detail;
  final double lineTotal;
}

/// Pure billing calculation helper matching `CheckoutModal` in `ModalsView.jsx`.
@immutable
class CheckoutBillSummary {
  const CheckoutBillSummary({
    required this.nights,
    required this.roomTotal,
    required this.addonLines,
    required this.addonsTotal,
    required this.minibar,
    required this.grandTotal,
    required this.depositPaid,
    required this.pendingDeposit,
    required this.remaining,
  });

  factory CheckoutBillSummary.compute({
    required RoomModel room,
    BookingModel? booking,
    double? minibarOverride,
  }) {
    final nights = (booking != null && booking.nights > 0) ? booking.nights : 1;
    final roomTotal = (room.price > 0 ? room.price : 0.0) * nights;

    final addonLines = <CheckoutAddonLine>[];
    var addonsTotal = 0.0;
    for (final addon in booking?.addons ?? const <String>[]) {
      final isPerNight = AddonPrices.isPerNight(addon);
      final unitPrice = AddonPrices.allPrices[addon] ??
          AddonPrices.priceFor(addon, nights: 1);
      final lineTotal = AddonPrices.priceFor(addon, nights: nights);
      addonsTotal += lineTotal;
      addonLines.add(
        CheckoutAddonLine(
          name: addon,
          detail: isPerNight
              ? '$nights ngày x ${CurrencyFormatter.formatVND(unitPrice)}'
              : 'Gói dịch vụ theo đơn',
          lineTotal: lineTotal,
        ),
      );
    }

    final existingMinibar = (booking != null && booking.minibar > 0)
        ? booking.minibar
        : 0.0;
    final minibar = minibarOverride != null
        ? (minibarOverride >= 0 ? minibarOverride : 0.0)
        : existingMinibar;

    final double grandTotal;
    if (booking != null && booking.totalAmount > 0) {
      if (minibarOverride != null) {
        final baseTotal = math.max(0.0, booking.totalAmount - existingMinibar);
        grandTotal = baseTotal + minibar;
      } else if (minibar > 0 &&
          (booking.totalAmount - (roomTotal + addonsTotal)).abs() < 1.0) {
        grandTotal = booking.totalAmount + minibar;
      } else {
        grandTotal = booking.totalAmount;
      }
    } else {
      grandTotal = roomTotal + addonsTotal + minibar;
    }

    final depositPaid = (booking != null && booking.paidAmount > 0)
        ? booking.paidAmount
        : 0.0;
    final pendingDeposit = (booking != null &&
            booking.depositAmount > depositPaid &&
            !booking.isCancelled &&
            !booking.isCompleted)
        ? (booking.depositAmount - depositPaid)
        : 0.0;
    final remaining = math.max(0.0, grandTotal - depositPaid);

    return CheckoutBillSummary(
      nights: nights,
      roomTotal: roomTotal,
      addonLines: List<CheckoutAddonLine>.unmodifiable(addonLines),
      addonsTotal: addonsTotal,
      minibar: minibar,
      grandTotal: grandTotal,
      depositPaid: depositPaid,
      pendingDeposit: pendingDeposit,
      remaining: remaining,
    );
  }

  final int nights;
  final double roomTotal;
  final List<CheckoutAddonLine> addonLines;
  final double addonsTotal;
  final double minibar;
  final double grandTotal;
  final double depositPaid;
  final double pendingDeposit;
  final double remaining;
}

/// Checkout Billing & Final Settlement screen matching `CheckoutModal` in `ModalsView.jsx`.
class CheckoutBillingScreen extends ConsumerStatefulWidget {
  const CheckoutBillingScreen({
    required this.args,
    super.key,
  });

  final CheckoutBillingArgs args;

  @override
  ConsumerState<CheckoutBillingScreen> createState() =>
      _CheckoutBillingScreenState();
}

class _CheckoutBillingScreenState extends ConsumerState<CheckoutBillingScreen> {
  final _cashGivenController = TextEditingController();
  late final TextEditingController _minibarController;
  String _selectedMethod = PaymentMethod.vietQr;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final initialMinibar = widget.args.booking?.minibar ?? 0.0;
    _minibarController = TextEditingController(
      text: initialMinibar > 0 ? initialMinibar.round().toString() : '0',
    );
  }

  @override
  void dispose() {
    _cashGivenController.dispose();
    _minibarController.dispose();
    super.dispose();
  }

  double get _parsedMinibar {
    final digitsOnly =
        _minibarController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0.0;
    return math.max(0.0, double.tryParse(digitsOnly) ?? 0.0);
  }

  CheckoutBillSummary get _bill => CheckoutBillSummary.compute(
        room: widget.args.room,
        booking: widget.args.booking,
        minibarOverride: _parsedMinibar,
      );

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ToastHelper.success(
      context,
      'Đã sao chép $label: $text',
      title: 'Đã sao chép',
    );
  }

  void _selectMethod(String method, CheckoutBillSummary bill) {
    setState(() {
      _selectedMethod = method;
      if (method == PaymentMethod.cash) {
        _cashGivenController.text = bill.remaining.round().toString();
      }
    });
  }

  Future<void> _finalizeCheckout(CheckoutBillSummary bill) async {
    if (_isSubmitting) return;

    final room = widget.args.room;
    final booking = widget.args.booking;
    final adminCtx = ref.read(adminContextProvider);
    final authUser = ref.read(authProvider).user;
    final staffName = adminCtx.effectiveStaff?.displayName ??
        authUser?.displayName ??
        'Lễ tân';

    setState(() => _isSubmitting = true);
    final ok = await ref.read(bookingsProvider.notifier).finalizeCheckout(
          room: room,
          booking: booking,
          totalAmount: bill.grandTotal,
          remaining: bill.remaining,
          method: _selectedMethod,
          staffName: staffName,
          minibar: bill.minibar,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      ToastHelper.success(
        context,
        'Phòng ${room.id} đã thu đủ tiền qua $_selectedMethod và chuyển sang buồng phòng dọn dẹp.',
        title: 'Quyết toán hoàn tất!',
      );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop(true);
        } else {
          router.go(AppRoutes.admin);
        }
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          'Không thể hoàn tất trả phòng lúc này.';
      ToastHelper.error(context, err, title: 'Quyết toán thất bại');
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.args.room;
    final booking = widget.args.booking;
    final bill = _bill;
    final invoiceId = booking?.id ?? 'HD-BILL';
    final todayLabel = DateFormat('dd/MM/yyyy').format(DateTime.now());
    final guestName = booking?.customerName.trim().isNotEmpty == true
        ? booking!.customerName.trim()
        : (room.currentGuest?.trim().isNotEmpty == true
            ? room.currentGuest!.trim()
            : 'Khách Lưu Trú');

    final cashGiven =
        double.tryParse(_cashGivenController.text.trim()) ?? 0.0;
    final cashChange = math.max(0.0, cashGiven - bill.remaining);
    final cashShortage = math.max(0.0, bill.remaining - cashGiven);

    final transferContent =
        VietQrHelper.normalizeContent('QUYET TOAN $invoiceId');
    final qrUrl = VietQrHelper.generateVietQrUrl(
      amount: bill.remaining,
      content: transferContent,
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(title: const Text('PHIẾU QUYẾT TOÁN TRẢ PHÒNG')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInvoiceCard(
              context,
              room: room,
              booking: booking,
              bill: bill,
              invoiceId: invoiceId,
              todayLabel: todayLabel,
              guestName: guestName,
            ),
            const SizedBox(height: 16),
            _buildPaymentSection(
              bill: bill,
              transferContent: transferContent,
              qrUrl: qrUrl,
              cashGiven: cashGiven,
              cashChange: cashChange,
              cashShortage: cashShortage,
            ),
            const SizedBox(height: 20),
            LuxuryButton(
              key: const Key('checkout_confirm_btn'),
              label: 'Xác Nhận Thu Đủ & Hoàn Tất Trả Phòng',
              icon: Icons.done_all_rounded,
              variant: LuxuryButtonVariant.gold,
              isLoading: _isSubmitting,
              fullWidth: true,
              onPressed: () => _finalizeCheckout(bill),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceCard(
    BuildContext context, {
    required RoomModel room,
    required BookingModel? booking,
    required CheckoutBillSummary bill,
    required String invoiceId,
    required String todayLabel,
    required String guestName,
  }) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        side: BorderSide(color: AppColors.goldPrimary.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const BrandLogo(width: 36, height: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GRAND HOTEL & RESORTS',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.navyDark,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Phiếu thanh toán & quyết toán tiền cọc',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navyDark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        invoiceId,
                        style: const TextStyle(
                          color: AppColors.goldLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      todayLabel,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KHÁCH HÀNG (CCCD)',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        guestName,
                        style: const TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${booking?.phone?.trim().isNotEmpty == true ? booking!.phone!.trim() : '---'} • CCCD: ${booking?.cccd?.trim().isNotEmpty == true ? booking!.cccd!.trim() : '---'}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'PHÒNG LƯU TRÚ',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Phòng ${room.id}',
                      style: const TextStyle(
                        color: AppColors.goldDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${room.name} (${room.type})',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'CHI TIẾT KHOẢN MỤC',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _BillItemRow(
              title: 'Tiền phòng (${room.name})',
              detail:
                  '${bill.nights} đêm x ${CurrencyFormatter.formatVND(room.price)}',
              amountText: CurrencyFormatter.formatVND(bill.roomTotal),
              isStrong: true,
            ),
            for (final addon in bill.addonLines) ...[
              const Divider(height: 14),
              _BillItemRow(
                title: 'Dịch vụ: ${addon.name}',
                detail: addon.detail,
                amountText: addon.lineTotal > 0
                    ? CurrencyFormatter.formatVND(addon.lineTotal)
                    : 'Đã bao gồm',
              ),
            ],
            const Divider(height: 16),
            TextField(
              key: const Key('checkout_minibar_field'),
              controller: _minibarController,
              enabled: !_isSubmitting && booking != null,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Phí Minibar / Phụ thu phát sinh (VNĐ)',
                hintText: '0',
                prefixIcon: Icon(
                  Icons.local_bar_outlined,
                  color: AppColors.goldDark,
                ),
                isDense: true,
              ),
            ),
            if (bill.minibar > 0) ...[
              const Divider(height: 14),
              _BillItemRow(
                title: 'Mini-bar & Dịch vụ phát sinh',
                detail: 'Phụ thu dịch vụ phòng',
                amountText: CurrencyFormatter.formatVND(bill.minibar),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(AppColors.radiusMd),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Column(
                children: [
                  _TotalRow(
                    label: 'Tổng chi phí kỳ nghỉ',
                    value: CurrencyFormatter.formatVND(bill.grandTotal),
                    valueColor: AppColors.navyDark,
                    isStrong: true,
                  ),
                  const SizedBox(height: 8),
                  _TotalRow(
                    label:
                        'Đã đặt cọc (${booking?.depositMethod?.trim().isNotEmpty == true ? booking!.depositMethod!.trim() : 'Đã cọc'})',
                    value: '- ${CurrencyFormatter.formatVND(bill.depositPaid)}',
                    valueColor: AppColors.purpleDark,
                  ),
                  if (bill.pendingDeposit > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      key: const Key('checkout_pending_deposit_warning'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: AppColors.warningDark,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Cảnh báo: Có ${CurrencyFormatter.formatVND(bill.pendingDeposit)} tiền cọc đang chờ duyệt (chưa tính vào đã thu).',
                              style: const TextStyle(
                                color: AppColors.warningDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      color: AppColors.goldPrimary,
                      thickness: 1.5,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'SỐ TIỀN CÒN PHẢI THU',
                          style: TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatVND(bill.remaining),
                        key: const Key('checkout_remaining_text'),
                        style: const TextStyle(
                          color: AppColors.dangerDark,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSection({
    required CheckoutBillSummary bill,
    required String transferContent,
    required String qrUrl,
    required double cashGiven,
    required double cashChange,
    required double cashShortage,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.point_of_sale_rounded,
                  size: 19,
                  color: AppColors.goldDark,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Phương Thức Thanh Toán Số Tiền Còn Lại',
                    style: TextStyle(
                      color: AppColors.navyDark,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MethodOptionCard(
                    key: const Key('checkout_method_vietqr'),
                    icon: Icons.qr_code_2_rounded,
                    title: 'VietQR',
                    subtitle: 'Chuyển khoản',
                    selected: _selectedMethod == PaymentMethod.vietQr,
                    onTap: _isSubmitting
                        ? null
                        : () => _selectMethod(PaymentMethod.vietQr, bill),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MethodOptionCard(
                    key: const Key('checkout_method_cash'),
                    icon: Icons.payments_outlined,
                    title: 'Tiền mặt',
                    subtitle: 'Tại quầy',
                    selected: _selectedMethod == PaymentMethod.cash,
                    onTap: _isSubmitting
                        ? null
                        : () => _selectMethod(PaymentMethod.cash, bill),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MethodOptionCard(
                    key: const Key('checkout_method_card'),
                    icon: Icons.credit_card_rounded,
                    title: 'Thẻ tín dụng',
                    subtitle: 'Quẹt POS',
                    selected: _selectedMethod == PaymentMethod.creditCard,
                    onTap: _isSubmitting
                        ? null
                        : () => _selectMethod(PaymentMethod.creditCard, bill),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_selectedMethod == PaymentMethod.vietQr)
              _buildVietQrBox(
                bill: bill,
                transferContent: transferContent,
                qrUrl: qrUrl,
              )
            else if (_selectedMethod == PaymentMethod.cash)
              _buildCashBox(
                bill: bill,
                cashGiven: cashGiven,
                cashChange: cashChange,
                cashShortage: cashShortage,
              )
            else
              _buildCardPosBox(bill: bill),
          ],
        ),
      ),
    );
  }

  Widget _buildVietQrBox({
    required CheckoutBillSummary bill,
    required String transferContent,
    required String qrUrl,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(
          color: AppColors.goldPrimary.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Khách quét mã VietQR bên dưới để thanh toán đúng số tiền còn lại:',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          Container(
            width: 184,
            height: 184,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.goldPrimary, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                key: const Key('checkout_vietqr_image'),
                imageUrl: qrUrl,
                fit: BoxFit.contain,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
                placeholder: (context, url) => const Center(
                  child: Icon(
                    Icons.qr_code_2_rounded,
                    size: 72,
                    color: AppColors.navyDark,
                  ),
                ),
                errorWidget: (context, url, error) => const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 72,
                      color: AppColors.navyDark,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'VietQR MB Bank',
                      style: TextStyle(
                        color: AppColors.navyDark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            CurrencyFormatter.formatVND(bill.remaining),
            style: const TextStyle(
              color: AppColors.goldLight,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Nội dung: $transferContent',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'MB Bank • STK: ${BankConfig.accountNo} • ${BankConfig.accountName}',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          LuxuryButton(
            key: const Key('checkout_copy_stk_btn'),
            label: 'Sao Chép STK',
            icon: Icons.copy_rounded,
            variant: LuxuryButtonVariant.outlineGold,
            isSmall: true,
            onPressed: _isSubmitting
                ? null
                : () => _copyText(BankConfig.accountNo, 'số tài khoản'),
          ),
        ],
      ),
    );
  }

  Widget _buildCashBox({
    required CheckoutBillSummary bill,
    required double cashGiven,
    required double cashChange,
    required double cashShortage,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            key: const Key('checkout_cash_given_field'),
            controller: _cashGivenController,
            enabled: !_isSubmitting,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Tiền khách đưa (VNĐ)',
              hintText: 'Nhập số tiền khách đưa',
              prefixIcon: Icon(
                Icons.payments_rounded,
                color: AppColors.successDark,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tiền thối lại cho khách:',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  CurrencyFormatter.formatVND(cashChange),
                  key: const Key('checkout_cash_change_text'),
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (cashGiven > 0 && cashShortage > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Khách đưa còn thiếu: ${CurrencyFormatter.formatVND(cashShortage)}',
              style: const TextStyle(
                color: AppColors.dangerDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardPosBox({required CheckoutBillSummary bill}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoLight.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.credit_score_rounded,
            color: AppColors.infoDark,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thanh Toán Qua Máy Quẹt Thẻ POS',
                  style: TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Thực hiện quẹt thẻ Visa / Mastercard / Napas trên máy POS với số tiền ${CurrencyFormatter.formatVND(bill.remaining)}, sau đó bấm Xác Nhận hoàn tất trả phòng.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillItemRow extends StatelessWidget {
  const _BillItemRow({
    required this.title,
    required this.detail,
    required this.amountText,
    this.isStrong = false,
  });

  final String title;
  final String detail;
  final String amountText;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColors.navyDark,
                  fontSize: 13.5,
                  fontWeight: isStrong ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          amountText,
          style: TextStyle(
            color: AppColors.navyDark,
            fontSize: 13.5,
            fontWeight: isStrong ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    required this.valueColor,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: isStrong ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: isStrong ? 14.5 : 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _MethodOptionCard extends StatelessWidget {
  const _MethodOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.navyDark : AppColors.backgroundLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.goldPrimary : AppColors.borderColor,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? AppColors.goldPrimary : AppColors.textSecondary,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? AppColors.goldLight : AppColors.navyDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white70 : AppColors.textMuted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
