import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/bookings/utils/checkout_bill_calculator.dart';
import 'package:hotel_mobile_app/features/admin/bookings/widgets/checkout_invoice_card.dart';
import 'package:hotel_mobile_app/features/admin/bookings/widgets/checkout_payment_section.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

export 'package:hotel_mobile_app/features/admin/bookings/utils/checkout_bill_calculator.dart'
    show CheckoutAddonLine, CheckoutBillSummary;

/// Checkout billing and final settlement screen.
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
    final parsed = double.tryParse(digitsOnly) ?? 0.0;
    return parsed.clamp(0.0, 1000000000.0);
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
      context.tr('Đã sao chép $label: $text', 'Copied $label: $text'),
      title: context.tr('Đã sao chép', 'Copied'),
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
    final isFullyPaid = bill.remaining <= 0;
    final settledMethod = isFullyPaid
        ? (booking?.depositMethod?.trim().isNotEmpty == true
            ? booking!.depositMethod!.trim()
            : 'thanh toán trước')
        : _selectedMethod;
    final ok = await ref.read(bookingsProvider.notifier).finalizeCheckout(
          room: room,
          booking: booking,
          totalAmount: bill.grandTotal,
          remaining: bill.remaining,
          method: settledMethod,
          staffName: staffName,
          minibar: bill.minibar,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      ToastHelper.success(
        context,
        context.tr(
          'Phòng ${room.id} đã thu đủ tiền qua $settledMethod và chuyển sang buồng phòng dọn dẹp.',
          'Room ${room.id} settled via ${DomainL10n.paymentMethod(settledMethod, isEn: true)} and queued for housekeeping.',
        ),
        title: context.tr('Quyết toán hoàn tất!', 'Checkout Complete!'),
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
          context.tr(
            'Không thể hoàn tất trả phòng lúc này.',
            'Unable to complete checkout right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Quyết toán thất bại', 'Checkout failed'),
      );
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

    final transactions =
        ref.watch(transactionsProvider.select((s) => s.transactions));
    final pendingVietQrAmount = booking == null
        ? 0.0
        : transactions
            .where(
              (tx) =>
                  tx.bookingId == booking.id &&
                  tx.status == TransactionStatus.pendingConfirmation &&
                  tx.method.trim().toLowerCase() == 'vietqr',
            )
            .fold<double>(0.0, (sum, tx) => sum + tx.amount);

    final isFullyPaid = bill.remaining <= 0;
    final rawCash = _cashGivenController.text.trim();
    final cashGiven = double.tryParse(rawCash) ?? 0.0;
    final cashExceedsLimit = cashGiven > 10000000000.0;
    final cashChange = math.max(0.0, cashGiven - bill.remaining);
    final cashShortage = math.max(0.0, bill.remaining - cashGiven);
    final hasCashShortfall = !isFullyPaid &&
        _selectedMethod == PaymentMethod.cash &&
        (rawCash.isEmpty || cashExceedsLimit || cashGiven < bill.remaining);

    final transferContent =
        VietQrHelper.normalizeContent('QUYET TOAN $invoiceId');
    final qrUrl = VietQrHelper.generateVietQrUrl(
      amount: bill.remaining,
      content: transferContent,
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          context.tr(
            'PHIẾU QUYẾT TOÁN TRẢ PHÒNG',
            'CHECKOUT & SETTLEMENT',
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckoutInvoiceCard(
              room: room,
              booking: booking,
              bill: bill,
              invoiceId: invoiceId,
              todayLabel: todayLabel,
              guestName: guestName,
              minibarController: _minibarController,
              isSubmitting: _isSubmitting,
              pendingVietQrAmount: pendingVietQrAmount,
              onMinibarChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            if (isFullyPaid)
              Container(
                key: const Key('checkout_fully_paid_notice'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(AppColors.radiusMd),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: AppColors.successDark,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr(
                          'Đơn đã thanh toán đủ. Bạn có thể hoàn tất trả phòng và chuyển phòng sang trạng thái đang dọn.',
                          'Booking is fully paid. You may complete check-out and queue the room for housekeeping.',
                        ),
                        style: const TextStyle(
                          color: AppColors.successDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              CheckoutPaymentSection(
                bill: bill,
                selectedMethod: _selectedMethod,
                isSubmitting: _isSubmitting,
                transferContent: transferContent,
                qrUrl: qrUrl,
                cashGivenController: _cashGivenController,
                cashGiven: cashGiven,
                cashChange: cashChange,
                cashShortage: cashShortage,
                onSelectMethod: (method) => _selectMethod(method, bill),
                onCashGivenChanged: (_) => setState(() {}),
                onCopyAccountNo: () => _copyText(
                  BankConfig.accountNo,
                  context.tr('số tài khoản', 'account number'),
                ),
              ),
            const SizedBox(height: 20),
            LuxuryButton(
              key: const Key('checkout_confirm_btn'),
              label: isFullyPaid
                  ? context.tr('Hoàn tất trả phòng', 'Complete check-out')
                  : context.tr(
                      'Xác Nhận Thu Đủ & Hoàn Tất Trả Phòng',
                      'Confirm Payment & Complete Checkout',
                    ),
              icon: Icons.done_all_rounded,
              variant: LuxuryButtonVariant.gold,
              isLoading: _isSubmitting,
              fullWidth: true,
              onPressed: hasCashShortfall ? null : () => _finalizeCheckout(bill),
            ),
          ],
        ),
      ),
    );
  }
}
