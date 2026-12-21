import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/features/admin/ledger/widgets/ledger_kpi_grid.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Card displaying a single ledger transaction and approval action when pending.
class LedgerTransactionCard extends StatelessWidget {
  const LedgerTransactionCard({
    super.key,
    required this.tx,
    required this.canConfirmPayment,
    required this.isConfirming,
    required this.onConfirm,
  });

  final TransactionModel tx;
  final bool canConfirmPayment;
  final bool isConfirming;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final isPending = tx.status == TransactionStatus.pendingConfirmation;
    final isCancelled = tx.status == TransactionStatus.cancelled;

    final amountColor = isPending
        ? AppColors.warningDark
        : (isCancelled ? AppColors.textMuted : AppColors.success);

    final isEn = context.isEn;
    final methodStyle = switch (tx.method) {
      PaymentMethod.cash => (
          label: context.tr('Tiền mặt', 'Cash'),
          bg: AppColors.warningLight,
          fg: AppColors.goldDark,
          icon: Icons.payments_outlined,
        ),
      PaymentMethod.creditCard => (
          label: context.tr('Thẻ tín dụng', 'Credit Card'),
          bg: AppColors.purpleLight,
          fg: AppColors.purpleDark,
          icon: Icons.credit_card_rounded,
        ),
      _ => (
          label: 'VietQR',
          bg: kLedgerVietQrBlueLight,
          fg: kLedgerVietQrBlue,
          icon: Icons.qr_code_2_rounded,
        ),
    };

    final displayStatus = isPending
        ? TransactionStatus.pendingConfirmation
        : (isCancelled ? TransactionStatus.cancelled : TransactionStatus.completed);

    return Container(
      key: Key('ledger_tx_card_${tx.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPending
              ? AppColors.warning.withValues(alpha: 0.6)
              : AppColors.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        DisplayFormatter.friendlyCode(
                          tx.id,
                          prefix: 'GD',
                          fallback: 'GD',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    if ((tx.bookingId ?? '').isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.borderColor),
                          ),
                          child: Text(
                            tx.bookingId!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              StatusBadge.fromStatus(displayStatus, compact: true),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.customerName.isNotEmpty
                          ? tx.customerName
                          : context.tr('Khách hàng', 'Guest'),
                      style: const TextStyle(
                        color: AppColors.navyDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DomainL10n.transactionType(tx.type, isEn: isEn),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${isCancelled ? '' : '+ '}${CurrencyFormatter.formatVND(tx.amount)}',
                style: TextStyle(
                  color: amountColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: methodStyle.bg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(methodStyle.icon, size: 13, color: methodStyle.fg),
                    const SizedBox(width: 4),
                    Text(
                      methodStyle.label,
                      style: TextStyle(
                        color: methodStyle.fg,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if ((tx.date ?? '').isNotEmpty)
                Text(
                  DateFormatter.formatDateTimeString(tx.date),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              if ((tx.staff ?? '').isNotEmpty)
                Text(
                  '• ${tx.staff!}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (isPending && canConfirmPayment) ...[
            const SizedBox(height: 12),
            LuxuryButton(
              key: Key('confirm_tx_btn_${tx.id}'),
              label: context.tr('Xác Nhận Đã Thu', 'Confirm Received'),
              icon: Icons.done_all_rounded,
              variant: LuxuryButtonVariant.emerald,
              isSmall: true,
              fullWidth: true,
              isLoading: isConfirming,
              onPressed: isConfirming ? null : onConfirm,
            ),
          ],
        ],
      ),
    );
  }
}

/// Empty state card shown when no transactions exist or match active filters.
class EmptyLedgerCard extends StatelessWidget {
  const EmptyLedgerCard({
    super.key,
    required this.hasFilters,
    required this.onClearFilters,
  });

  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            hasFilters
                ? context.tr(
                    'Không có giao dịch khớp bộ lọc',
                    'No transactions match your filters',
                  )
                : context.tr(
                    'Chưa có giao dịch thu chi nào',
                    'No transactions yet',
                  ),
            style: const TextStyle(
              color: AppColors.navyDark,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? context.tr(
                    'Thử thay đổi từ khóa tìm kiếm, phương thức hoặc trạng thái duyệt.',
                    'Try changing your search keyword, payment method, or status.',
                  )
                : context.tr(
                    'Các giao dịch VietQR, tiền mặt và thẻ POS sẽ xuất hiện tại đây.',
                    'VietQR, cash, and POS card payments will appear here.',
                  ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
              label: Text(context.tr('Xóa bộ lọc', 'Clear filters')),
            ),
          ],
        ],
      ),
    );
  }
}
