import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/dashboard_toolbar.dart';

/// 12-month comparative revenue matrix table across all available years.
class RevenueMatrixCard extends StatelessWidget {
  const RevenueMatrixCard({
    super.key,
    required this.matrix,
    required this.isExporting,
    required this.onExportExcel,
  });

  final RevenueMatrixData matrix;
  final bool isExporting;
  final VoidCallback onExportExcel;

  static const TextStyle _headerStyle = TextStyle(
    color: AppColors.navyDark,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final years = matrix.availableYears.isNotEmpty
        ? matrix.availableYears
        : const [2024, 2025, 2026];
    final focusYear = matrix.focusYear;
    final prevYear = matrix.prevFocusYear;
    final focusShort = (focusYear % 100).toString().padLeft(2, '0');
    final prevShort = (prevYear % 100).toString().padLeft(2, '0');

    return DashboardSectionCard(
      title: context.tr(
        'Bảng Ma Trận Doanh Thu 12 Tháng',
        '12-Month Revenue Matrix',
      ),
      icon: Icons.table_chart_outlined,
      trailing: TextButton.icon(
        onPressed: isExporting ? null : onExportExcel,
        icon: const Icon(Icons.download_rounded, size: 16),
        label: Text(context.tr('Xuất Excel', 'Export Excel')),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          dataRowMinHeight: 38,
          dataRowMaxHeight: 44,
          columnSpacing: 18,
          horizontalMargin: 8,
          headingRowColor: WidgetStateProperty.all(AppColors.backgroundLight),
          columns: [
            DataColumn(
              label: Text(context.tr('Tháng', 'Month'), style: _headerStyle),
            ),
            for (final y in years)
              DataColumn(label: Text('$y (₫)', style: _headerStyle)),
            DataColumn(
              label: Text('$focusShort vs $prevShort', style: _headerStyle),
            ),
            DataColumn(
              label: Text(
                context.tr('Đêm ($focusShort)', 'Nights ($focusShort)'),
                style: _headerStyle,
              ),
            ),
            DataColumn(
              label: Text(
                context.tr('Lấp đầy', 'Occupancy'),
                style: _headerStyle,
              ),
            ),
            DataColumn(label: Text('ADR ($focusShort)', style: _headerStyle)),
          ],
          rows: [
            for (final row in matrix.rows)
              DataRow(
                cells: [
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(
                        isEn
                            ? 'Month ${row.month.toString().padLeft(2, '0')}'
                            : 'Tháng ${row.month.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  for (final y in years)
                    DataCell(
                      Opacity(
                        opacity: row.isIncluded ? 1 : 0.45,
                        child: Text(
                          CurrencyFormatter.formatVND(row.revenueForYear(y)),
                          style: y == focusYear
                              ? const TextStyle(
                                  color: AppColors.goldDark,
                                  fontWeight: FontWeight.w700,
                                )
                              : null,
                        ),
                      ),
                    ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: _GrowthText(
                        growth: row.effectiveGrowthFocusVsPrev,
                      ),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(
                        isEn
                            ? '${row.effectiveNightsFocus} nights'
                            : '${row.effectiveNightsFocus} đêm',
                      ),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text('${row.effectiveOccFocus}%'),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(
                        CurrencyFormatter.formatVND(row.effectiveAdrFocus),
                      ),
                    ),
                  ),
                ],
              ),
            DataRow(
              color: WidgetStateProperty.all(
                AppColors.goldLight.withValues(alpha: 0.25),
              ),
              cells: [
                DataCell(
                  Text(
                    context.tr('TỔNG CỘNG CẢ NĂM', 'FULL YEAR TOTAL'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                for (final y in years)
                  DataCell(
                    Text(
                      CurrencyFormatter.formatVND(matrix.grandForYear(y)),
                      style: TextStyle(
                        color: y == focusYear ? AppColors.goldDeep : null,
                        fontWeight:
                            y == focusYear ? FontWeight.w800 : FontWeight.w700,
                      ),
                    ),
                  ),
                DataCell(
                  _GrowthText(growth: matrix.effectiveGrandGrowthFocusVsPrev),
                ),
                DataCell(
                  Text(
                    isEn
                        ? '${CurrencyFormatter.formatNumber(matrix.effectiveGrandNightsFocus)} nights'
                        : '${CurrencyFormatter.formatNumber(matrix.effectiveGrandNightsFocus)} đêm',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    '${matrix.effectiveGrandOccFocus}%',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    CurrencyFormatter.formatVND(matrix.effectiveGrandAdrFocus),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GrowthText extends StatelessWidget {
  const _GrowthText({required this.growth});

  final double? growth;

  @override
  Widget build(BuildContext context) {
    final g = growth ?? 0;
    final isPositive = g > 0;
    return Text(
      isPositive ? '+${g.toStringAsFixed(1)}%' : '${g.toStringAsFixed(1)}%',
      style: TextStyle(
        color: isPositive ? AppColors.successDark : AppColors.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    );
  }
}
