import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/booking_price_calculator.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_room_header_and_selector.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Section 3: Optional 5-star add-on service checkboxes.
class BookingAddonsSection extends StatelessWidget {
  const BookingAddonsSection({
    required this.breakfast,
    required this.pickup,
    required this.spa,
    required this.isSubmitting,
    required this.onBreakfastChanged,
    required this.onPickupChanged,
    required this.onSpaChanged,
    super.key,
  });

  final bool breakfast;
  final bool pickup;
  final bool spa;
  final bool isSubmitting;
  final ValueChanged<bool> onBreakfastChanged;
  final ValueChanged<bool> onPickupChanged;
  final ValueChanged<bool> onSpaChanged;

  @override
  Widget build(BuildContext context) {
    return BookingSectionCard(
      title: '3. Dịch Vụ Gia Tăng 5 Sao',
      icon: Icons.room_service_rounded,
      child: Column(
        children: [
          _AddonCheckboxTile(
            key: const Key('booking_addon_breakfast'),
            title: AddonPrices.breakfastMichelin,
            subtitle: '+200.000 ₫ / đêm',
            value: breakfast,
            onChanged: isSubmitting
                ? null
                : (v) => onBreakfastChanged(v ?? false),
          ),
          const Divider(),
          _AddonCheckboxTile(
            key: const Key('booking_addon_pickup'),
            title: AddonPrices.airportPickup,
            subtitle: '+450.000 ₫ (trọn gói)',
            value: pickup,
            onChanged: isSubmitting ? null : (v) => onPickupChanged(v ?? false),
          ),
          const Divider(),
          _AddonCheckboxTile(
            key: const Key('booking_addon_spa'),
            title: AddonPrices.lotusSpa,
            subtitle: '+600.000 ₫ (trọn gói)',
            value: spa,
            onChanged: isSubmitting ? null : (v) => onSpaChanged(v ?? false),
          ),
        ],
      ),
    );
  }
}

/// Section 4: Deposit percentage and payment method selectors.
class BookingPaymentPlanSection extends StatelessWidget {
  const BookingPaymentPlanSection({
    required this.isWalkIn,
    required this.isOnlineNoDeposit,
    required this.depositPercent,
    required this.paymentMethod,
    required this.isSubmitting,
    required this.onDepositPercentChanged,
    required this.onPaymentMethodChanged,
    super.key,
  });

  static const List<({int value, String label})> _depositOptions = [
    (value: 50, label: 'Đặt Cọc 50% (Đảm bảo giữ phòng 5 sao)'),
    (value: 100, label: 'Thanh Toán Toàn Bộ 100%'),
    (value: 0, label: 'Không Đặt Cọc – Thanh Toán Khi Trả Phòng (0%)'),
  ];

  static const List<({String value, String label})> _paymentOptions = [
    (value: PaymentMethod.vietQr, label: 'Chuyển Khoản VietQR (Quét mã)'),
    (value: PaymentMethod.creditCard, label: 'Thẻ Tín Dụng (Visa / Mastercard)'),
    (value: PaymentMethod.cash, label: 'Tiền Mặt Khi Check-in'),
  ];

  static const List<({String value, String label})>
      _onlineDepositPaymentOptions = [
    (value: PaymentMethod.vietQr, label: 'Chuyển Khoản VietQR (Quét mã)'),
  ];

  final bool isWalkIn;
  final bool isOnlineNoDeposit;
  final int depositPercent;
  final String paymentMethod;
  final bool isSubmitting;
  final ValueChanged<int> onDepositPercentChanged;
  final ValueChanged<String> onPaymentMethodChanged;

  @override
  Widget build(BuildContext context) {
    final availablePaymentOptions =
        isWalkIn ? _paymentOptions : _onlineDepositPaymentOptions;
    final dropdownPaymentMethod =
        availablePaymentOptions.any((opt) => opt.value == paymentMethod)
            ? paymentMethod
            : availablePaymentOptions.first.value;

    return BookingSectionCard(
      title: '4. Mức Cọc & Phương Thức Thanh Toán',
      icon: Icons.payments_rounded,
      borderColor: AppColors.primaryBorder,
      child: Column(
        children: [
          DropdownButtonFormField<int>(
            key: const Key('booking_deposit_selector'),
            initialValue: depositPercent,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Mức đặt cọc',
              prefixIcon: Icon(
                Icons.percent_rounded,
                color: AppColors.primary,
              ),
            ),
            items: _depositOptions
                .map(
                  (opt) => DropdownMenuItem<int>(
                    value: opt.value,
                    child: Text(
                      opt.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                )
                .toList(),
            onChanged: isSubmitting
                ? null
                : (val) {
                    if (val != null) {
                      onDepositPercentChanged(val);
                    }
                  },
          ),
          const SizedBox(height: 12),
          if (isOnlineNoDeposit)
            Container(
              key: const Key('booking_pay_at_hotel_notice'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppColors.radiusControl),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Thanh toán 0 ₫ hôm nay — thanh toán toàn bộ khi trả phòng tại khách sạn',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            DropdownButtonFormField<String>(
              key: const Key('booking_payment_method_selector'),
              initialValue: dropdownPaymentMethod,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Phương thức thanh toán cọc',
                prefixIcon: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: AppColors.primary,
                ),
              ),
              items: availablePaymentOptions
                  .map(
                    (opt) => DropdownMenuItem<String>(
                      value: opt.value,
                      child: Text(
                        opt.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: isSubmitting
                  ? null
                  : (val) {
                      if (val != null) {
                        onPaymentMethodChanged(val);
                      }
                    },
            ),
        ],
      ),
    );
  }
}

/// Cost breakdown card showing room total, add-ons, deposit due, and remaining balance.
class BookingCostSummaryCard extends StatelessWidget {
  const BookingCostSummaryCard({
    required this.breakdown,
    super.key,
  });

  final BookingPriceBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8),
                Text(
                  'Tóm Tắt Chi Phí Dự Kiến',
                  style: TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SummaryRow(
              label: 'Thời gian lưu trú',
              value: '${breakdown.nights} đêm',
              isStrong: true,
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Tiền phòng gốc',
              value: CurrencyFormatter.formatVND(breakdown.roomPriceTotal),
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Phí dịch vụ gia tăng',
              value: CurrencyFormatter.formatVND(breakdown.addonTotal),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(),
            ),
            _SummaryRow(
              label: 'Tổng giá trị đơn phòng',
              value: CurrencyFormatter.formatVND(breakdown.grandTotal),
              isStrong: true,
              valueColor: AppColors.onSurface,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppColors.radiusControl),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Số Tiền Cần Đặt Cọc Ngay:',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatVND(breakdown.depositNeeded),
                    key: const Key('booking_deposit_amount_text'),
                    style: AppTheme.monoStyle(
                      fontSize: 17,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Còn lại thanh toán khi trả phòng',
              value: CurrencyFormatter.formatVND(breakdown.remainingAmount),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddonCheckboxTile extends StatelessWidget {
  const _AddonCheckboxTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColors.primary,
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.onSurface,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.monoStyle(
          fontSize: 12,
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isStrong = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isStrong;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 13.5,
          ),
        ),
        Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: isStrong ? 14.5 : 13.5,
            color: valueColor ?? AppColors.onSurface,
            fontWeight: isStrong ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
