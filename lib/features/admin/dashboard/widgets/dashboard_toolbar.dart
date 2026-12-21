import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';

/// Filter toolbar and dual Excel export triggers for the multi-year revenue dashboard.
class DashboardRevenueToolbarCard extends StatelessWidget {
  const DashboardRevenueToolbarCard({
    super.key,
    required this.yearFilter,
    required this.periodFilter,
    required this.isExporting,
    required this.onYearChanged,
    required this.onPeriodChanged,
    required this.onExportExcel,
    this.availableYears = const [2024, 2025, 2026],
    this.roomTypeFilter = 'ALL',
    this.onRoomTypeChanged,
    this.onExportDetailedExcel,
  });

  final String yearFilter;
  final String periodFilter;
  final bool isExporting;
  final ValueChanged<String> onYearChanged;
  final ValueChanged<String> onPeriodChanged;
  final VoidCallback onExportExcel;
  final List<int> availableYears;
  final String roomTypeFilter;
  final ValueChanged<String>? onRoomTypeChanged;
  final VoidCallback? onExportDetailedExcel;

  @override
  Widget build(BuildContext context) {
    final years = availableYears.isNotEmpty
        ? (List<int>.from(availableYears)..sort())
        : const [2024, 2025, 2026];
    final firstYear = years.first;
    final lastYear = years.last;
    final yearCount = years.length;
    final effectiveYearFilter = yearFilter == RevenueYearFilter.all ||
            years.contains(int.tryParse(yearFilter))
        ? yearFilter
        : lastYear.toString();

    final yearItems = <String, String>{
      RevenueYearFilter.all:
          context.tr('Tất cả $yearCount năm', 'All $yearCount years'),
      for (final y in years.reversed)
        y.toString(): context.tr('Năm $y', 'Year $y'),
    };
    const roomTypeOptions = ['ALL', 'Villa', 'Suite', 'Superior', 'Standard'];
    final effectiveRoomType = roomTypeOptions.contains(roomTypeFilter)
        ? roomTypeFilter
        : 'ALL';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'BÁO CÁO DOANH THU $yearCount NĂM ($firstYear - $lastYear)',
                        '$yearCount-YEAR REVENUE REPORT ($firstYear - $lastYear)',
                      ),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(
                        'Thống kê thời gian thực & xuất báo cáo Excel 2 sheet',
                        'Real-time analytics & 2-sheet Excel export',
                      ),
                      style: const TextStyle(
                        color: AppColors.onSurfaceMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FilterDropdown(
                key: const Key('dashboard_year_filter'),
                value: effectiveYearFilter,
                items: yearItems,
                onChanged: onYearChanged,
              ),
              _FilterDropdown(
                key: const Key('dashboard_period_filter'),
                value: periodFilter,
                items: {
                  RevenuePeriodFilter.all:
                      context.tr('Cả năm (12T)', 'Full year (12M)'),
                  RevenuePeriodFilter.q1:
                      context.tr('Quý 1 (T1–T3)', 'Q1 (Jan–Mar)'),
                  RevenuePeriodFilter.q2:
                      context.tr('Quý 2 (T4–T6)', 'Q2 (Apr–Jun)'),
                  RevenuePeriodFilter.q3:
                      context.tr('Quý 3 (T7–T9)', 'Q3 (Jul–Sep)'),
                  RevenuePeriodFilter.q4:
                      context.tr('Quý 4 (T10–T12)', 'Q4 (Oct–Dec)'),
                },
                onChanged: onPeriodChanged,
              ),
              if (onRoomTypeChanged != null)
                _FilterDropdown(
                  key: const Key('dashboard_room_type_filter'),
                  value: effectiveRoomType,
                  items: {
                    'ALL': context.tr('Mọi hạng phòng', 'All rooms'),
                    'Villa': 'Villa',
                    'Suite': 'Suite',
                    'Superior': 'Superior',
                    'Standard': 'Standard',
                  },
                  onChanged: onRoomTypeChanged!,
                ),
              FilledButton.icon(
                key: const Key('dashboard_export_excel_btn'),
                onPressed: isExporting ? null : onExportExcel,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emeraldAction,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: isExporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.file_download_outlined, size: 18),
                label: Text(
                  isExporting
                      ? context.tr('Đang xuất...', 'Exporting...')
                      : context.tr('Xuất Excel (.xlsx)', 'Export Excel (.xlsx)'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
              if (onExportDetailedExcel != null)
                OutlinedButton.icon(
                  key: const Key('dashboard_export_detailed_btn'),
                  onPressed: isExporting ? null : onExportDetailedExcel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primaryBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.table_rows_outlined, size: 17),
                  label: Text(
                    context.tr(
                      'Chi tiết (.xlsx)',
                      'Details (.xlsx)',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: AppColors.surface,
          iconEnabledColor: AppColors.primary,
          style: const TextStyle(
            color: AppColors.onSurface,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
          items: items.entries
              .map(
                (entry) => DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}

/// Shared section container card for dashboard charts, tables, and summaries.
class DashboardSectionCard extends StatelessWidget {
  const DashboardSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.goldDark, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
