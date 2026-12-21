import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';

/// Filter toolbar and Excel export trigger for the 3-year revenue dashboard.
class DashboardRevenueToolbarCard extends StatelessWidget {
  const DashboardRevenueToolbarCard({
    super.key,
    required this.yearFilter,
    required this.periodFilter,
    required this.isExporting,
    required this.onYearChanged,
    required this.onPeriodChanged,
    required this.onExportExcel,
  });

  final String yearFilter;
  final String periodFilter;
  final bool isExporting;
  final ValueChanged<String> onYearChanged;
  final ValueChanged<String> onPeriodChanged;
  final VoidCallback onExportExcel;

  @override
  Widget build(BuildContext context) {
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BÁO CÁO DOANH THU 3 NĂM (2024 - 2026)',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Thống kê thời gian thực & xuất báo cáo Excel 2 sheet',
                      style: TextStyle(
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
                value: yearFilter,
                items: const {
                  RevenueYearFilter.all: 'Tất cả 3 năm',
                  RevenueYearFilter.y2026: 'Năm 2026',
                  RevenueYearFilter.y2025: 'Năm 2025',
                  RevenueYearFilter.y2024: 'Năm 2024',
                },
                onChanged: onYearChanged,
              ),
              _FilterDropdown(
                key: const Key('dashboard_period_filter'),
                value: periodFilter,
                items: const {
                  RevenuePeriodFilter.all: 'Cả năm (12T)',
                  RevenuePeriodFilter.q1: 'Quý 1 (T1–T3)',
                  RevenuePeriodFilter.q2: 'Quý 2 (T4–T6)',
                  RevenuePeriodFilter.q3: 'Quý 3 (T7–T9)',
                  RevenuePeriodFilter.q4: 'Quý 4 (T10–T12)',
                },
                onChanged: onPeriodChanged,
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
                  isExporting ? 'Đang xuất...' : 'Xuất Excel (.xlsx)',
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
      padding: const EdgeInsets.symmetric(horizontal: 12),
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
                  child: Text(entry.value),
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
