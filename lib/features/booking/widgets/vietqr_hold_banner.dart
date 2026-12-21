import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';

/// Countdown banner for VietQR 10-minute room hold status.
class VietQrHoldBanner extends StatelessWidget {
  const VietQrHoldBanner({
    required this.isExpired,
    required this.isWarning,
    required this.countdownLabel,
    required this.progress,
    super.key,
  });

  final bool isExpired;
  final bool isWarning;
  final String countdownLabel;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final isDanger = isExpired || isWarning;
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
                isExpired
                    ? Icons.timer_off_rounded
                    : Icons.hourglass_bottom_rounded,
                size: 18,
                color: textColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isExpired
                      ? context.tr(
                          'Đã hết thời gian giữ chỗ — phòng đã tự động mở lại cho khách khác.',
                          'Hold expired — this room has been released automatically.',
                        )
                      : context.tr(
                          'Đang giữ chỗ phòng cho bạn · Hoàn tất trong:',
                          'Room held for you · Complete payment within:',
                        ),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!isExpired)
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
          if (!isExpired) ...[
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

/// Bank beneficiary details, transfer syntax box, and copy buttons for VietQR payment.
class VietQrBankDetailsSection extends StatelessWidget {
  const VietQrBankDetailsSection({
    required this.transferContent,
    required this.disabled,
    required this.onCopyAccount,
    required this.onCopyContent,
    super.key,
  });

  final String transferContent;
  final bool disabled;
  final VoidCallback onCopyAccount;
  final VoidCallback onCopyContent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(AppColors.radiusControl),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            children: [
              VietQrBankDetailRow(
                label: context.tr('Ngân hàng thụ hưởng', 'Beneficiary bank'),
                value: 'MB BANK (Quân Đội)',
              ),
              const SizedBox(height: 10),
              VietQrBankDetailRow(
                label:
                    context.tr('Số tài khoản khách sạn', 'Hotel account no.'),
                value: BankConfig.accountNo,
                highlightValue: true,
              ),
              const SizedBox(height: 10),
              VietQrBankDetailRow(
                label: context.tr('Tên người thụ hưởng', 'Beneficiary name'),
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
            borderRadius: BorderRadius.circular(AppColors.radiusControl),
            border: Border.all(color: AppColors.primaryBorder),
          ),
          child: VietQrBankDetailRow(
            label: context.tr('Cú pháp chuyển khoản', 'Transfer memo'),
            value: transferContent,
            highlightValue: true,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: LuxuryButton(
                key: const Key('vietqr_copy_account_btn'),
                label: context.tr('Sao Chép STK', 'Copy Account'),
                icon: Icons.copy_rounded,
                variant: LuxuryButtonVariant.outlineGold,
                isSmall: true,
                fullWidth: true,
                onPressed: disabled ? null : onCopyAccount,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LuxuryButton(
                key: const Key('vietqr_copy_content_btn'),
                label: context.tr('Sao Chép Nội Dung', 'Copy Memo'),
                icon: Icons.content_copy_rounded,
                variant: LuxuryButtonVariant.outlineGold,
                isSmall: true,
                fullWidth: true,
                onPressed: disabled ? null : onCopyContent,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Key-value row displaying bank transfer metadata inside the VietQR payment card.
class VietQrBankDetailRow extends StatelessWidget {
  const VietQrBankDetailRow({
    required this.label,
    required this.value,
    this.highlightValue = false,
    super.key,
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
