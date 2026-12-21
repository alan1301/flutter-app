import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';

const Color kLedgerVietQrBlue = Color(0xFF0284C7);
const Color kLedgerVietQrBlueLight = Color(0xFFE0F2FE);

/// Summary KPI grid showing total collected, VietQR, cash, card POS, and deposit holding.
class LedgerKpiGrid extends StatelessWidget {
  const LedgerKpiGrid({
    super.key,
    required this.totalCollected,
    required this.approvedCount,
    required this.vietQrTotal,
    required this.vietQrConfirmedCount,
    required this.pendingCount,
    required this.cashTotal,
    required this.cashCount,
    required this.cardTotal,
    required this.cardCount,
    required this.depositHolding,
    this.onTapPending,
  });

  final double totalCollected;
  final int approvedCount;
  final double vietQrTotal;
  final int vietQrConfirmedCount;
  final int pendingCount;
  final double cashTotal;
  final int cashCount;
  final double cardTotal;
  final int cardCount;
  final double depositHolding;
  final VoidCallback? onTapPending;

  @override
  Widget build(BuildContext context) {
    final vietQrSub = pendingCount > 0
        ? context.tr(
            '$vietQrConfirmedCount đã duyệt • $pendingCount chờ duyệt',
            '$vietQrConfirmedCount approved • $pendingCount pending',
          )
        : context.tr(
            '$vietQrConfirmedCount đã duyệt',
            '$vietQrConfirmedCount approved',
          );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_total'),
                title: context.tr('Tổng Thực Thu', 'Total Collected'),
                value: CurrencyFormatter.formatVND(totalCollected),
                subtitle: context.tr(
                  'Bao gồm cọc & quyết toán ($approvedCount GD)',
                  'Deposits & settlements ($approvedCount tx)',
                ),
                icon: Icons.account_balance_rounded,
                accentColor: AppColors.success,
                badgeBackground: AppColors.successLight,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_vietqr'),
                title: 'VietQR',
                value: CurrencyFormatter.formatVND(vietQrTotal),
                subtitle: vietQrSub,
                icon: Icons.qr_code_2_rounded,
                accentColor: kLedgerVietQrBlue,
                badgeBackground: kLedgerVietQrBlueLight,
                onTap: pendingCount > 0 ? onTapPending : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_cash'),
                title: context.tr('Tiền Mặt', 'Cash'),
                value: CurrencyFormatter.formatVND(cashTotal),
                subtitle: context.tr(
                  '$cashCount lần thu tiền mặt',
                  '$cashCount cash payments',
                ),
                icon: Icons.payments_rounded,
                accentColor: AppColors.goldDark,
                badgeBackground: AppColors.warningLight,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _LedgerKpiCard(
                key: const Key('ledger_kpi_card_pos'),
                title: context.tr('Thẻ POS / Tín dụng', 'POS / Credit Card'),
                value: CurrencyFormatter.formatVND(cardTotal),
                subtitle: context.tr(
                  '$cardCount lần quẹt thẻ POS',
                  '$cardCount card payments',
                ),
                icon: Icons.credit_card_rounded,
                accentColor: AppColors.primary,
                badgeBackground: AppColors.primarySoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          key: const Key('ledger_kpi_deposit'),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.purpleLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.savings_rounded,
                  color: AppColors.purple,
                  size: 15,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('Tiền Cọc Đang Giữ', 'Deposits Held'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatVND(depositHolding),
                style: const TextStyle(
                  color: AppColors.purple,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LedgerKpiCard extends StatelessWidget {
  const _LedgerKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.badgeBackground,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color badgeBackground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: badgeBackground,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: accentColor, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: accentColor,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
