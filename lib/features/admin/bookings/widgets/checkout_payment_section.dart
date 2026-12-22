import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/admin/bookings/utils/checkout_bill_calculator.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Checkout payment method selector and VietQR / Cash / POS instruction boxes.
class CheckoutPaymentSection extends StatelessWidget {
  const CheckoutPaymentSection({
    super.key,
    required this.bill,
    required this.selectedMethod,
    required this.isSubmitting,
    required this.transferContent,
    required this.qrUrl,
    required this.cashGivenController,
    required this.cashGiven,
    required this.cashChange,
    required this.cashShortage,
    required this.onSelectMethod,
    required this.onCashGivenChanged,
    required this.onCopyAccountNo,
  });

  final CheckoutBillSummary bill;
  final String selectedMethod;
  final bool isSubmitting;
  final String transferContent;
  final String qrUrl;
  final TextEditingController cashGivenController;
  final double cashGiven;
  final double cashChange;
  final double cashShortage;
  final ValueChanged<String> onSelectMethod;
  final ValueChanged<String> onCashGivenChanged;
  final VoidCallback onCopyAccountNo;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.point_of_sale_rounded,
                  size: 19,
                  color: AppColors.goldDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      'Phương Thức Thanh Toán Số Tiền Còn Lại',
                      'Settlement Payment Method',
                    ),
                    style: const TextStyle(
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
                    subtitle: context.tr('Chuyển khoản', 'Bank transfer'),
                    selected: selectedMethod == PaymentMethod.vietQr,
                    onTap: isSubmitting
                        ? null
                        : () => onSelectMethod(PaymentMethod.vietQr),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MethodOptionCard(
                    key: const Key('checkout_method_cash'),
                    icon: Icons.payments_outlined,
                    title: context.tr('Tiền mặt', 'Cash'),
                    subtitle: context.tr('Tại quầy', 'At desk'),
                    selected: selectedMethod == PaymentMethod.cash,
                    onTap: isSubmitting
                        ? null
                        : () => onSelectMethod(PaymentMethod.cash),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MethodOptionCard(
                    key: const Key('checkout_method_card'),
                    icon: Icons.credit_card_rounded,
                    title: context.tr('Thẻ tín dụng', 'Credit Card'),
                    subtitle: context.tr('Quẹt POS', 'POS terminal'),
                    selected: selectedMethod == PaymentMethod.creditCard,
                    onTap: isSubmitting
                        ? null
                        : () => onSelectMethod(PaymentMethod.creditCard),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (selectedMethod == PaymentMethod.vietQr)
              _buildVietQrBox(context)
            else if (selectedMethod == PaymentMethod.cash)
              _buildCashBox(context)
            else
              _buildCardPosBox(context),
          ],
        ),
      ),
    );
  }

  Widget _buildVietQrBox(BuildContext context) {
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
          Text(
            context.tr(
              'Khách quét mã VietQR bên dưới để thanh toán đúng số tiền còn lại:',
              'Ask the guest to scan the VietQR code below to pay the exact balance:',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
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
            context.tr(
              'Nội dung: $transferContent',
              'Memo: $transferContent',
            ),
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
            label: context.tr('Sao Chép STK', 'Copy Account'),
            icon: Icons.copy_rounded,
            variant: LuxuryButtonVariant.outlineGold,
            isSmall: true,
            onPressed: isSubmitting ? null : onCopyAccountNo,
          ),
        ],
      ),
    );
  }

  Widget _buildCashBox(BuildContext context) {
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
            controller: cashGivenController,
            enabled: !isSubmitting,
            keyboardType: TextInputType.number,
            maxLength: 11,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: onCashGivenChanged,
            decoration: InputDecoration(
              counterText: '',
              labelText: context.tr('Tiền khách đưa (VNĐ)', 'Cash received (VND)'),
              hintText: context.tr(
                'Nhập số tiền khách đưa',
                'Enter amount received',
              ),
              prefixIcon: const Icon(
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
                Text(
                  context.tr(
                    'Tiền thối lại cho khách:',
                    'Change due to guest:',
                  ),
                  style: const TextStyle(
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
          if (cashGivenController.text.trim().isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Vui lòng nhập số tiền khách đưa.',
                'Please enter the cash amount received.',
              ),
              style: const TextStyle(
                color: AppColors.dangerDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ] else if (cashShortage > 0) ...[
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Khách đưa còn thiếu: ${CurrencyFormatter.formatVND(cashShortage)}',
                'Short by: ${CurrencyFormatter.formatVND(cashShortage)}',
              ),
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

  Widget _buildCardPosBox(BuildContext context) {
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
                Text(
                  context.tr(
                    'Thanh Toán Qua Máy Quẹt Thẻ POS',
                    'POS Card Terminal Payment',
                  ),
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Thực hiện quẹt thẻ Visa / Mastercard / Napas trên máy POS với số tiền ${CurrencyFormatter.formatVND(bill.remaining)}, sau đó bấm Xác Nhận hoàn tất trả phòng.',
                    'Charge ${CurrencyFormatter.formatVND(bill.remaining)} via Visa / Mastercard / Napas on the POS terminal, then tap Confirm to complete checkout.',
                  ),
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
