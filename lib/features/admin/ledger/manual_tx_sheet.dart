import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Opens a modal bottom sheet for recording a direct ledger receipt (`ManualTxModal`).
Future<TransactionModel?> showManualTxSheet(BuildContext context) {
  return showModalBottomSheet<TransactionModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => const ManualTxSheet(),
  );
}

/// Form bottom sheet for recording direct cash/VietQR/card payments (`POST /public/transactions`).
class ManualTxSheet extends ConsumerStatefulWidget {
  const ManualTxSheet({super.key});

  @override
  ConsumerState<ManualTxSheet> createState() => _ManualTxSheetState();
}

class _ManualTxSheetState extends ConsumerState<ManualTxSheet> {
  static const List<({String value, String label})> _methodOptions = [
    (value: PaymentMethod.vietQr, label: 'Chuyển khoản VietQR'),
    (value: PaymentMethod.cash, label: 'Tiền mặt tại quầy'),
    (value: PaymentMethod.creditCard, label: 'Thẻ tín dụng / POS'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _customerController = TextEditingController();
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();

  String _selectedCategory = TransactionCategory.service;
  String _selectedBookingId = 'THU-LE';
  String _lastAutoFilledGuest = '';
  String _selectedMethod = PaymentMethod.vietQr;
  bool _isSubmitting = false;

  int _bookingSortPriority(String status) {
    switch (status) {
      case BookingStatus.checkedIn:
        return 0;
      case BookingStatus.pendingCheckIn:
        return 1;
      case BookingStatus.pendingPaymentVerification:
        return 2;
      case BookingStatus.holding:
        return 3;
      case BookingStatus.completed:
        return 4;
      default:
        return 5;
    }
  }

  List<BookingModel> _eligibleBookings(List<BookingModel> allBookings) {
    final eligible = allBookings
        .where((b) => !b.isCancelled && !b.isExpiredHold)
        .toList();
    eligible.sort(
      (a, b) => _bookingSortPriority(a.status)
          .compareTo(_bookingSortPriority(b.status)),
    );
    return eligible;
  }

  void _handleBookingChanged(
    String? nextBookingId,
    List<BookingModel> eligibleBookings,
  ) {
    if (nextBookingId == null) return;
    setState(() => _selectedBookingId = nextBookingId);

    final currentGuest = _customerController.text.trim();
    final canAutoFill =
        currentGuest.isEmpty || currentGuest == _lastAutoFilledGuest;
    if (!canAutoFill) return;

    if (nextBookingId == 'THU-LE') {
      if (currentGuest == _lastAutoFilledGuest) {
        _customerController.clear();
        _lastAutoFilledGuest = '';
      }
      return;
    }

    for (final b in eligibleBookings) {
      if (b.id == nextBookingId) {
        final name = b.customerName.trim();
        _customerController.text = name;
        _lastAutoFilledGuest = name;
        break;
      }
    }
  }

  @override
  void dispose() {
    _customerController.dispose();
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final customerName = _customerController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final reason = _reasonController.text.trim();

    setState(() => _isSubmitting = true);
    final saved =
        await ref.read(transactionsProvider.notifier).createManualTransaction(
              customerName: customerName,
              amount: amount,
              method: _selectedMethod,
              reason: reason,
              category: _selectedCategory,
              bookingId: _selectedBookingId,
            );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (saved != null) {
      ToastHelper.success(
        context,
        context.tr(
          'Đã ghi nhận +${CurrencyFormatter.formatVND(saved.amount)} từ ${saved.customerName} vào sổ quỹ.',
          'Recorded +${CurrencyFormatter.formatVND(saved.amount)} from ${saved.customerName} in the ledger.',
        ),
        title: context.tr('Thu tiền thành công', 'Payment recorded'),
      );
      Navigator.of(context).pop(saved);
    } else {
      final err = ref.read(transactionsProvider).errorMessage ??
          context.tr(
            'Không thể ghi nhận giao dịch lúc này.',
            'Unable to record transaction right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Lỗi ghi nhận thu tiền', 'Failed to record payment'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final allBookings = ref.watch(bookingsProvider.select((s) => s.bookings));
    final eligibleBookings = _eligibleBookings(allBookings);
    final validBookingId = _selectedBookingId == 'THU-LE' ||
            eligibleBookings.any((b) => b.id == _selectedBookingId)
        ? _selectedBookingId
        : 'THU-LE';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
                      Icons.receipt_long_rounded,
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
                            'Ghi Nhận Thu Tiền / Đặt Cọc Trực Tiếp',
                            'Record Direct Payment / Deposit',
                          ),
                          style: const TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          context.tr(
                            'Hạch toán vào sổ quỹ (Mã đơn: $validBookingId)',
                            'Posted to ledger (Ref: $validBookingId)',
                          ),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Đóng', 'Close'),
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('manual_tx_category_field'),
                initialValue: _selectedCategory,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Hạng Mục Doanh Thu *',
                    'Revenue Category *',
                  ),
                  prefixIcon: const Icon(
                    Icons.category_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                items: [
                  DropdownMenuItem<String>(
                    value: TransactionCategory.service,
                    child: Text(
                      context.tr(
                        'Dịch vụ / Minibar',
                        'Service / Minibar',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: TransactionCategory.room,
                    child: Text(
                      context.tr(
                        'Tiền phòng / Phụ thu',
                        'Room / Surcharge',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('manual_tx_booking_field'),
                initialValue: validBookingId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Gắn Với Đơn Đặt Phòng',
                    'Linked Booking',
                  ),
                  prefixIcon: const Icon(
                    Icons.link_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                items: [
                  DropdownMenuItem<String>(
                    value: 'THU-LE',
                    child: Text(
                      context.tr(
                        'Thu lẻ (không gắn đơn)',
                        'Walk-in / Standalone (THU-LE)',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (final b in eligibleBookings)
                    DropdownMenuItem<String>(
                      value: b.id,
                      child: Text(
                        '${b.id} • P.${b.roomId} — ${b.customerName} (${b.status})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (val) => _handleBookingChanged(val, eligibleBookings),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('manual_tx_customer_field'),
                controller: _customerController,
                enabled: !_isSubmitting,
                maxLength: 120,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: context.tr('Tên Khách Hàng *', 'Guest Name *'),
                  hintText: context.tr(
                    'VD: Khách VIP Trịnh Thăng Bình',
                    'e.g. John Doe (VIP)',
                  ),
                  counterText: '',
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) => FormValidators.validateHumanName(
                  value,
                  min: 2,
                  max: 120,
                  labelVi: 'tên khách hàng',
                  labelEn: 'guest name',
                  isEn: context.isEn,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('manual_tx_amount_field'),
                controller: _amountController,
                enabled: !_isSubmitting,
                maxLength: 11,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Số Tiền Thu (VNĐ) *',
                    'Amount Collected (VND) *',
                  ),
                  hintText: context.tr('VD: 1500000', 'e.g. 1500000'),
                  counterText: '',
                  prefixIcon: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) => FormValidators.validatePositiveVnd(
                  value,
                  max: 10000000000,
                  isEn: context.isEn,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('manual_tx_method_field'),
                initialValue: _selectedMethod,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Hình Thức Thanh Toán *',
                    'Payment Method *',
                  ),
                  prefixIcon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                items: _methodOptions
                    .map(
                      (opt) => DropdownMenuItem<String>(
                        value: opt.value,
                        child: Text(
                          switch (opt.value) {
                            PaymentMethod.vietQr => context.tr(
                                'Chuyển khoản VietQR',
                                'VietQR Bank Transfer',
                              ),
                            PaymentMethod.cash => context.tr(
                                'Tiền mặt tại quầy',
                                'Cash at Front Desk',
                              ),
                            _ => context.tr(
                                'Thẻ tín dụng / POS',
                                'Credit Card / POS',
                              ),
                          },
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedMethod = val);
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('manual_tx_reason_field'),
                controller: _reasonController,
                enabled: !_isSubmitting,
                maxLines: 2,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Lý Do / Nội Dung Thu *',
                    'Reason / Description *',
                  ),
                  hintText: _selectedCategory == TransactionCategory.room
                      ? context.tr(
                          'VD: Đặt cọc phòng 301 / Phụ thu nhận phòng sớm',
                          'e.g. Deposit for Room 301 / Early check-in fee',
                        )
                      : context.tr(
                          'VD: Minibar / Giặt ủi / Spa / Buffet sáng',
                          'e.g. Minibar / Laundry / Spa / Breakfast buffet',
                        ),
                  counterText: '',
                  prefixIcon: const Icon(
                    Icons.description_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return context.tr(
                      'Vui lòng nhập lý do hoặc nội dung thu.',
                      'Please enter a payment description.',
                    );
                  }
                  if (trimmed.length < 3 || trimmed.length > 300) {
                    return context.tr(
                      'Nội dung thu phải từ 3 đến 300 ký tự.',
                      'Description must be 3–300 characters.',
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              LuxuryButton(
                key: const Key('manual_tx_submit_btn'),
                label: context.tr(
                  'Lưu Giao Dịch Vào Sổ Quỹ',
                  'Save Transaction to Ledger',
                ),
                icon: Icons.check_circle_outline_rounded,
                variant: LuxuryButtonVariant.gold,
                isLoading: _isSubmitting,
                fullWidth: true,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
