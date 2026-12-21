import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/dashboard_toolbar.dart';

/// 12-month comparative revenue matrix table across 2024–2026.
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
            const DataColumn(label: Text('2024 (₫)', style: _headerStyle)),
            const DataColumn(label: Text('2025 (₫)', style: _headerStyle)),
            const DataColumn(label: Text('2026 (₫)', style: _headerStyle)),
            const DataColumn(label: Text('26 vs 25', style: _headerStyle)),
            DataColumn(
              label: Text(
                context.tr('Đêm (26)', 'Nights (26)'),
                style: _headerStyle,
              ),
            ),
            DataColumn(
              label: Text(
                context.tr('Lấp đầy', 'Occupancy'),
                style: _headerStyle,
              ),
            ),
            const DataColumn(label: Text('ADR (26)', style: _headerStyle)),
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
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(CurrencyFormatter.formatVND(row.rev2024)),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(CurrencyFormatter.formatVND(row.rev2025)),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(
                        CurrencyFormatter.formatVND(row.rev2026),
                        style: const TextStyle(
                          color: AppColors.goldDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: _GrowthText(growth: row.growth26vs25),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(
                        isEn
                            ? '${row.nights2026} nights'
                            : '${row.nights2026} đêm',
                      ),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text('${row.occ2026}%'),
                    ),
                  ),
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(CurrencyFormatter.formatVND(row.adr2026)),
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
                DataCell(
                  Text(
                    CurrencyFormatter.formatVND(matrix.grand2024),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    CurrencyFormatter.formatVND(matrix.grand2025),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    CurrencyFormatter.formatVND(matrix.grand2026),
                    style: const TextStyle(
                      color: AppColors.goldDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                DataCell(_GrowthText(growth: matrix.grandGrowth26vs25)),
                DataCell(
                  Text(
                    isEn
                        ? '${CurrencyFormatter.formatNumber(matrix.grandNights2026)} nights'
                        : '${CurrencyFormatter.formatNumber(matrix.grandNights2026)} đêm',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    '${matrix.grandOcc2026}%',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataCell(
                  Text(
                    CurrencyFormatter.formatVND(matrix.grandAdr2026),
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
