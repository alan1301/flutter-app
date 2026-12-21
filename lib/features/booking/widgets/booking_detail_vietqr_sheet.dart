import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Opens a modal bottom sheet displaying the VietQR transfer code and copy actions.
Future<void> showBookingDetailVietQrSheet({
  required BuildContext context,
  required BookingModel booking,
  required double pendingDeposit,
  required void Function(String text, String label) onCopyText,
}) async {
  final transferContent = VietQrHelper.normalizeContent('DAT COC ${booking.id}');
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
                sheetContext.tr(
                  'MÃ CHUYỂN KHOẢN VIETQR',
                  'VIETQR TRANSFER CODE',
                ),
                style: AppTheme.monoStyle(
                  fontSize: 12.5,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sheetContext.tr(
                  'Quét mã NAPAS 24/7 để hoàn tất tiền cọc cho đơn ${booking.id}',
                  'Scan with NAPAS 24/7 banking app to complete deposit for ${booking.id}',
                ),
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
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    _SheetBankRow(
                      label: sheetContext.tr('Ngân hàng', 'Bank'),
                      value: 'MB BANK (Quân Đội)',
                    ),
                    const SizedBox(height: 8),
                    _SheetBankRow(
                      label: sheetContext.tr('Số tài khoản', 'Account No.'),
                      value: BankConfig.accountNo,
                      highlight: true,
                    ),
                    const SizedBox(height: 8),
                    _SheetBankRow(
                      label: sheetContext.tr('Chủ tài khoản', 'Account Name'),
                      value: BankConfig.accountName,
                    ),
                    const SizedBox(height: 8),
                    _SheetBankRow(
                      label: sheetContext.tr('Nội dung CK', 'Transfer Memo'),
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
                      label: sheetContext.tr('Sao Chép STK', 'Copy Account'),
                      icon: Icons.copy_rounded,
                      variant: LuxuryButtonVariant.outlineGold,
                      isSmall: true,
                      fullWidth: true,
                      onPressed: () => onCopyText(
                        BankConfig.accountNo,
                        sheetContext.tr('số tài khoản', 'account number'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LuxuryButton(
                      key: const Key('detail_vietqr_copy_content_btn'),
                      label:
                          sheetContext.tr('Sao Chép Nội Dung', 'Copy Memo'),
                      icon: Icons.content_copy_rounded,
                      variant: LuxuryButtonVariant.outlineGold,
                      isSmall: true,
                      fullWidth: true,
                      onPressed: () => onCopyText(
                        transferContent,
                        sheetContext.tr(
                          'nội dung chuyển khoản',
                          'transfer memo',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LuxuryButton(
                key: const Key('detail_vietqr_close_btn'),
                label: sheetContext.tr('Đóng', 'Close'),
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
