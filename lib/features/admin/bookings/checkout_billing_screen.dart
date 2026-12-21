import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/bookings/utils/checkout_bill_calculator.dart';
import 'package:hotel_mobile_app/features/admin/bookings/widgets/checkout_invoice_card.dart';
import 'package:hotel_mobile_app/features/admin/bookings/widgets/checkout_payment_section.dart';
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
            CheckoutInvoiceCard(
              room: room,
              booking: booking,
              bill: bill,
              invoiceId: invoiceId,
              todayLabel: todayLabel,
              guestName: guestName,
              minibarController: _minibarController,
              isSubmitting: _isSubmitting,
              onMinibarChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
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
              onCopyAccountNo: () =>
                  _copyText(BankConfig.accountNo, 'số tài khoản'),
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
}
