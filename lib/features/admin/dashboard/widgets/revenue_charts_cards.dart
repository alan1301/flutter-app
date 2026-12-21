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
    this.availableYears,
  });

  final HistoricalRevenueData historical;
  final String yearFilter;
  final String periodFilter;
  final List<int>? availableYears;

  @override
  Widget build(BuildContext context) {
    final targetMonths = RevenueCalculator.targetMonthsForPeriod(periodFilter);
    final years = (availableYears != null && availableYears!.isNotEmpty)
        ? (List<int>.from(availableYears!)..sort())
        : RevenueCalculator.resolveAvailableYears(
            monthly: historical.monthly,
            transactions: historical.confirmedTransactions,
          );
    final yearCount = years.length;
    final lastYear = years.last;
    final prevYear = years.length >= 2 ? years[years.length - 2] : lastYear - 1;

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

    final activeYears = yearFilter == RevenueYearFilter.all
        ? years
        : [int.tryParse(yearFilter) ?? lastYear];

    const fallbackColors = <Color>[
      AppColors.textMuted,
      AppColors.purple,
      AppColors.emeraldAction,
    ];

    Color colorForYear(int year) {
      if (year == lastYear) return AppColors.goldPrimary;
      if (year == prevYear) return AppColors.info;
      final idx = years.indexOf(year);
      return fallbackColors[(idx >= 0 ? idx : 0) % fallbackColors.length];
    }

    final bars = <LineChartBarData>[];
    final barYears = <int>[];
    for (final year in activeYears) {
      final isFocus = year == lastYear;
      final isPrev = year == prevYear;
      final color = colorForYear(year);
      bars.add(
        LineChartBarData(
          spots: spotsForYear(year),
          isCurved: true,
          curveSmoothness: 0.3,
          color: color,
          barWidth: isFocus ? 3.5 : (isPrev ? 2.5 : 2),
          belowBarData: isFocus
              ? BarAreaData(
                  show: true,
                  color: AppColors.goldPrimary.withValues(alpha: 0.16),
                )
              : BarAreaData(show: false),
          dotData: FlDotData(show: isFocus),
        ),
      );
      barYears.add(year);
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
        'Xu Hướng Doanh Thu 12 Tháng & So Sánh $yearCount Năm',
        '12-Month Revenue Trend & $yearCount-Year Comparison',
      ),
      icon: Icons.show_chart_rounded,
      trailing: Wrap(
        spacing: 10,
        children: [
          for (final y in barYears)
            _LegendDot(color: colorForYear(y), label: '$y'),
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
                      : lastYear;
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
