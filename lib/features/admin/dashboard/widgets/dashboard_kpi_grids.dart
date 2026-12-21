import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';

/// Responsive KPI grid for revenue, occupancy, ADR, RevPAR, and cashflow metrics.
class DashboardFinancialKpiGrid extends StatelessWidget {
  const DashboardFinancialKpiGrid({
    super.key,
    required this.canViewRev,
    required this.canViewKpi,
    required this.summary,
  });

  final bool canViewRev;
  final bool canViewKpi;
  final RevenueSummary summary;

  @override
  Widget build(BuildContext context) {
    final totalRevBase = summary.totalRevenue > 0 ? summary.totalRevenue : 1.0;
    final servicePct = ((summary.serviceRevenue / totalRevBase) * 100).round();

    final cards = <Widget>[
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_net_revenue'),
          label: context.tr('Tổng Doanh Thu Thuần', 'Total Net Revenue'),
          value: CurrencyFormatter.formatVND(summary.totalRevenue),
          subtitle: context.tr('Lũy kế theo bộ lọc', 'Filtered cumulative total'),
          badgeText: _KpiCard._localizeGrowthBadge(
            context,
            summary.yoyGrowthText,
          ),
          accentColor: AppColors.goldDark,
          iconBgColor: AppColors.goldLight,
          icon: Icons.monetization_on_outlined,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_room_vs_service'),
          label: context.tr('Tiền Phòng vs Dịch Vụ', 'Room vs. Services'),
          value: CurrencyFormatter.formatVND(summary.roomRevenue),
          subtitle: context.tr(
            'Dịch vụ & Minibar: ${CurrencyFormatter.formatVND(summary.serviceRevenue)} ($servicePct%)',
            'Services & Minibar: ${CurrencyFormatter.formatVND(summary.serviceRevenue)} ($servicePct%)',
          ),
          accentColor: AppColors.info,
          iconBgColor: AppColors.infoLight,
          icon: Icons.apartment_rounded,
        ),
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_nights_occ'),
          label: context.tr(
            'Số Đêm Phòng & Lấp Đầy',
            'Room Nights & Occupancy',
          ),
          value: context.tr(
            '${CurrencyFormatter.formatNumber(summary.totalNights)} Đêm',
            '${CurrencyFormatter.formatNumber(summary.totalNights)} Nights',
          ),
          subtitle: context.tr(
            'Tỷ lệ lấp đầy TB: ${summary.avgOcc}%',
            'Avg occupancy: ${summary.avgOcc}%',
          ),
          accentColor: AppColors.emeraldAction,
          iconBgColor: AppColors.successLight,
          icon: Icons.bed_rounded,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_adr_revpar'),
          label: context.tr('Chỉ Số ADR & RevPAR', 'ADR & RevPAR'),
          value: 'ADR: ${CurrencyFormatter.formatVND(summary.adr)}',
          subtitle: context.tr(
            'RevPAR: ${CurrencyFormatter.formatVND(summary.revPar)} / phòng',
            'RevPAR: ${CurrencyFormatter.formatVND(summary.revPar)} / room',
          ),
          accentColor: AppColors.purpleDark,
          iconBgColor: AppColors.purpleLight,
          icon: Icons.pie_chart_outline_rounded,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_deposit_settled'),
          label: context.tr(
            'Dòng Tiền Cọc & Thực Thu',
            'Deposits & Settled Cash',
          ),
          value: context.tr(
            'Cọc: ${CurrencyFormatter.formatVND(summary.depositCollected)}',
            'Deposit: ${CurrencyFormatter.formatVND(summary.depositCollected)}',
          ),
          subtitle: context.tr(
            'Thực thu thanh toán: ${CurrencyFormatter.formatVND(summary.settledRevenue)}',
            'Settled revenue: ${CurrencyFormatter.formatVND(summary.settledRevenue)}',
          ),
          accentColor: AppColors.warningDark,
          iconBgColor: AppColors.warningLight,
          icon: Icons.account_balance_wallet_outlined,
        ),
    ];

    if (cards.isEmpty) return const SizedBox.shrink();
    return _ResponsiveKpiLayout(cards: cards);
  }
}

/// Responsive KPI grid for current room status counts and cash collected.
class DashboardRoomStatusKpiGrid extends StatelessWidget {
  const DashboardRoomStatusKpiGrid({
    super.key,
    required this.canViewRev,
    required this.canViewKpi,
    required this.kpis,
  });

  final bool canViewRev;
  final bool canViewKpi;
  final RoomStatusKpiSummary kpis;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_total_rooms'),
          label: context.tr('Tổng Số Phòng', 'Total Rooms'),
          value: '${kpis.totalRooms}',
          subtitle: context.tr('Hệ thống phòng lưu trú', 'Room inventory'),
          accentColor: AppColors.infoDark,
          iconBgColor: AppColors.infoLight,
          icon: Icons.domain_rounded,
        ),
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_available_rooms'),
          label: context.tr('Phòng Đang Trống', 'Available Rooms'),
          value: '${kpis.availableRooms}',
          subtitle: context.tr(
            '${kpis.reservedRooms} phòng đang chờ nhận',
            '${kpis.reservedRooms} reserved awaiting check-in',
          ),
          accentColor: AppColors.success,
          iconBgColor: AppColors.successLight,
          icon: Icons.meeting_room_outlined,
        ),
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_occupied_rooms'),
          label: context.tr('Phòng Đang Thuê', 'Occupied Rooms'),
          value: '${kpis.occupiedRooms}',
          subtitle: context.tr(
            'Tỷ lệ lấp đầy: ${kpis.occRate}%',
            'Occupancy rate: ${kpis.occRate}%',
          ),
          accentColor: AppColors.danger,
          iconBgColor: AppColors.dangerLight,
          icon: Icons.how_to_reg_rounded,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_total_collected'),
          label: context.tr('Thực Thu Tiền Về', 'Cash Collected'),
          value: CurrencyFormatter.formatVND(kpis.totalCollected),
          subtitle: context.tr(
            'Cọc đang giữ: ${CurrencyFormatter.formatVND(kpis.totalDepositHolding)}',
            'Deposits held: ${CurrencyFormatter.formatVND(kpis.totalDepositHolding)}',
          ),
          accentColor: AppColors.goldDark,
          iconBgColor: AppColors.goldLight,
          icon: Icons.savings_outlined,
        ),
    ];

    if (cards.isEmpty) return const SizedBox.shrink();
    return _ResponsiveKpiLayout(cards: cards);
  }
}

class _ResponsiveKpiLayout extends StatelessWidget {
  const _ResponsiveKpiLayout({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 840 ? 3 : (width >= 340 ? 2 : 1);
        const spacing = 10.0;
        final itemWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(growable: false),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accentColor,
    required this.iconBgColor,
    required this.icon,
    this.badgeText,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color accentColor;
  final Color iconBgColor;
  final IconData icon;
  final String? badgeText;

  static String _localizeGrowthBadge(BuildContext context, String raw) {
    if (!context.isEn) return raw;
    if (raw == 'Năm Cơ Sở') return 'Base Year';
    if (raw == 'Chưa có dữ liệu năm trước') return 'No prior-year data';
    final actualMatch = RegExp(r'^Dữ liệu thực tế (\d{4})$').firstMatch(raw);
    if (actualMatch != null) return '${actualMatch.group(1)} actuals';
    final summaryMatch = RegExp(r'^Tổng Hợp (\d+) Năm$').firstMatch(raw);
    if (summaryMatch != null) return '${summaryMatch.group(1)}-Year Summary';
    if (raw.endsWith('Lũy Kế')) {
      return raw.replaceFirst('Lũy Kế', 'Cumulative');
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: accentColor, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accentColor,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (badgeText != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(AppColors.radiusFull),
              ),
              child: Text(
                badgeText!,
                style: const TextStyle(
                  color: AppColors.successDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
