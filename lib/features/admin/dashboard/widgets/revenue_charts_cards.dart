import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/dashboard_toolbar.dart';

/// Multi-year monthly revenue trend line chart card.
class RevenueTrendChartCard extends StatelessWidget {
  const RevenueTrendChartCard({
    super.key,
    required this.historical,
    required this.yearFilter,
    required this.periodFilter,
  });

  final HistoricalRevenueData historical;
  final String yearFilter;
  final String periodFilter;

  @override
  Widget build(BuildContext context) {
    final targetMonths = RevenueCalculator.targetMonthsForPeriod(periodFilter);

    List<FlSpot> spotsForYear(int year) {
      return [
        for (var i = 0; i < targetMonths.length; i++)
          FlSpot(
            i.toDouble(),
            ((historical.findMonth(year, targetMonths[i])?.total ?? 0) /
                    1000000)
                .roundToDouble(),
          ),
      ];
    }

    final include2024 =
        yearFilter == RevenueYearFilter.all || yearFilter == RevenueYearFilter.y2024;
    final include2025 =
        yearFilter == RevenueYearFilter.all || yearFilter == RevenueYearFilter.y2025;
    final include2026 =
        yearFilter == RevenueYearFilter.all || yearFilter == RevenueYearFilter.y2026;

    final bars = <LineChartBarData>[];
    final barYears = <int>[];

    if (include2024) {
      bars.add(
        LineChartBarData(
          spots: spotsForYear(2024),
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.textMuted,
          barWidth: 2,
          dotData: const FlDotData(show: false),
        ),
      );
      barYears.add(2024);
    }
    if (include2025) {
      bars.add(
        LineChartBarData(
          spots: spotsForYear(2025),
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.info,
          barWidth: 2.5,
          dotData: const FlDotData(show: false),
        ),
      );
      barYears.add(2025);
    }
    if (include2026) {
      bars.add(
        LineChartBarData(
          spots: spotsForYear(2026),
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.goldPrimary,
          barWidth: 3.5,
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.goldPrimary.withValues(alpha: 0.16),
          ),
          dotData: const FlDotData(show: true),
        ),
      );
      barYears.add(2026);
    }

    double rawMax = 0;
    for (final bar in bars) {
      for (final spot in bar.spots) {
        if (spot.y > rawMax) rawMax = spot.y;
      }
    }
    final safeMaxY = rawMax > 0 ? (rawMax * 1.2).ceilToDouble() : 10.0;
    final yInterval = math.max(1.0, (safeMaxY / 4).ceilToDouble());

    final isEn = context.isEn;
    return DashboardSectionCard(
      title: context.tr(
        'Xu Hướng Doanh Thu 12 Tháng & So Sánh 3 Năm',
        '12-Month Revenue Trend & 3-Year Comparison',
      ),
      icon: Icons.show_chart_rounded,
      trailing: Wrap(
        spacing: 10,
        children: [
          if (include2024) const _LegendDot(color: AppColors.textMuted, label: '2024'),
          if (include2025) const _LegendDot(color: AppColors.info, label: '2025'),
          if (include2026)
            const _LegendDot(color: AppColors.goldPrimary, label: '2026'),
        ],
      ),
      child: SizedBox(
        height: 220,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: math.max(1, targetMonths.length - 1).toDouble(),
            minY: 0,
            maxY: safeMaxY,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: yInterval,
              getDrawingHorizontalLine: (_) => const FlLine(
                color: AppColors.borderColor,
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 48,
                  interval: yInterval,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    space: 4,
                    child: Text(
                      CurrencyFormatter.formatCompactVND(
                        value * 1000000,
                        isEn: isEn,
                      ),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final idx = value.round();
                    if (idx < 0 || idx >= targetMonths.length) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 6,
                      child: Text(
                        isEn
                            ? 'M${targetMonths[idx]}'
                            : 'T${targetMonths[idx]}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => AppColors.navyDark,
                getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                  final year = spot.barIndex < barYears.length
                      ? barYears[spot.barIndex]
                      : 2026;
                  return LineTooltipItem(
                    '$year: ${CurrencyFormatter.formatCompactVND(spot.y * 1000000, isEn: isEn)} ₫',
                    const TextStyle(
                      color: AppColors.goldLight,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
            lineBarsData: bars,
          ),
        ),
      ),
    );
  }
}

/// Donut breakdown chart card by room type or payment channel.
class RevenueDonutChartCard extends StatelessWidget {
  const RevenueDonutChartCard({
    super.key,
    required this.donutMode,
    required this.slices,
    required this.onModeChanged,
  });

  final String donutMode;
  final List<DonutSlice> slices;
  final ValueChanged<String> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final hasData = slices.isNotEmpty && slices.any((s) => s.value > 0);
    final total = slices.fold<double>(0, (sum, item) => sum + item.value);

    final chartSections = hasData
        ? slices
            .map(
              (slice) => PieChartSectionData(
                value: slice.value,
                color: Color(slice.colorValue),
                radius: 34,
                showTitle: total > 0 && (slice.value / total) >= 0.08,
                title: total > 0
                    ? '${((slice.value / total) * 100).round()}%'
                    : '',
                titleStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
            .toList(growable: false)
        : [
            PieChartSectionData(
              value: 1,
              color: AppColors.borderColor,
              radius: 30,
              showTitle: false,
            ),
          ];

    final isEn = context.isEn;
    return DashboardSectionCard(
      title: donutMode == 'room'
          ? context.tr(
              'Tỷ Trọng Theo Hạng Phòng',
              'Share by Room Category',
            )
          : context.tr(
              'Tỷ Trọng Theo Kênh Thanh Toán',
              'Share by Payment Method',
            ),
      icon: Icons.donut_large_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('donut_mode_room'),
                label: Text(context.tr('Theo Hạng Phòng', 'By Room Category')),
                selected: donutMode == 'room',
                selectedColor: AppColors.navyDark,
                labelStyle: TextStyle(
                  color: donutMode == 'room'
                      ? AppColors.goldLight
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                onSelected: (_) => onModeChanged('room'),
              ),
              ChoiceChip(
                key: const Key('donut_mode_payment'),
                label: Text(
                  context.tr('Theo Kênh Thanh Toán', 'By Payment Method'),
                ),
                selected: donutMode == 'payment',
                selectedColor: AppColors.navyDark,
                labelStyle: TextStyle(
                  color: donutMode == 'payment'
                      ? AppColors.goldLight
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                onSelected: (_) => onModeChanged('payment'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 185,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 44,
                sectionsSpace: 2,
                sections: chartSections,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!hasData)
            Center(
              child: Text(
                context.tr('Chưa có dữ liệu thực tế', 'No data available yet'),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else
            Column(
              children: slices.map((slice) {
                final pct =
                    total > 0 ? ((slice.value / total) * 100).round() : 0;
                final valueLabel = donutMode == 'room'
                    ? context.tr(
                        '${slice.value.round()} đơn ($pct%)',
                        '${slice.value.round()} bookings ($pct%)',
                      )
                    : '${CurrencyFormatter.formatVND(slice.value)} ($pct%)';
                final sliceLabel = donutMode == 'room'
                    ? DomainL10n.roomType(slice.label, isEn: isEn)
                    : DomainL10n.paymentMethod(slice.label, isEn: isEn);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(slice.colorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sliceLabel,
                          style: const TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        valueLabel,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
