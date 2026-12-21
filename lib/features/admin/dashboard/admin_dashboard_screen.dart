import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/excel_export_service.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// 3-year Revenue Analytics, KPIs, fl_chart visualizations, 12-month matrix, and Excel export.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.onNavigateTab,
  });

  final void Function(String tabId) onNavigateTab;

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String _yearFilter = RevenueYearFilter.y2026;
  String _periodFilter = RevenuePeriodFilter.all;
  String _donutMode = 'room';
  bool _isExporting = false;

  @override
  Widget build(BuildContext context) {
    final adminCtx = ref.watch(adminContextProvider);
    final roomsState = ref.watch(roomsProvider);
    final bookingsState = ref.watch(bookingsProvider);
    final txState = ref.watch(transactionsProvider);

    final rooms = roomsState.rooms;
    final bookings = bookingsState.bookings;
    final transactions = txState.transactions;

    final canViewKpi = adminCtx.checkPermission(PermissionKeys.viewKpi);
    final canViewRev = adminCtx.checkPermission(PermissionKeys.viewRevenue);
    final canManageBookings =
        adminCtx.checkPermission(PermissionKeys.manageBookings);

    final hasDashboardAccess = canViewKpi || canViewRev || canManageBookings;
    final allCollectionsEmpty =
        rooms.isEmpty && bookings.isEmpty && transactions.isEmpty;
    final isInitialLoading = hasDashboardAccess &&
        allCollectionsEmpty &&
        !roomsState.hasLoaded &&
        !bookingsState.hasLoaded &&
        !txState.hasLoaded &&
        (roomsState.isLoading || bookingsState.isLoading || txState.isLoading);
    final initialError = hasDashboardAccess && allCollectionsEmpty
        ? (roomsState.errorMessage ??
            bookingsState.errorMessage ??
            txState.errorMessage)
        : null;

    final historical = txState.financialSummary != null
        ? RevenueCalculator.fromFinancialSummary(
            txState.financialSummary!,
            roomCount: rooms.length,
            confirmedTransactions: txState.confirmedTransactions,
          )
        : RevenueCalculator.buildDynamicHistoricalRevenue(
            transactions: transactions,
            bookings: bookings,
            rooms: rooms,
          );
    final summary = RevenueCalculator.computeSummary(
      historical: historical,
      yearFilter: _yearFilter,
      periodFilter: _periodFilter,
      roomCount: rooms.length,
    );
    final matrix = RevenueCalculator.computeMatrix(
      historical: historical,
      periodFilter: _periodFilter,
    );
    final baseRoomKpis = RevenueCalculator.computeRoomStatusKpis(
      rooms: rooms,
      bookings: bookings,
      transactions: transactions,
    );
    final roomKpis = txState.financialSummary != null
        ? RoomStatusKpiSummary(
            totalRooms: baseRoomKpis.totalRooms,
            availableRooms: baseRoomKpis.availableRooms,
            occupiedRooms: baseRoomKpis.occupiedRooms,
            reservedRooms: baseRoomKpis.reservedRooms,
            cleaningRooms: baseRoomKpis.cleaningRooms,
            occRate: baseRoomKpis.occRate,
            totalCollected: txState.financialSummary!.totalCollected,
            totalDepositHolding: txState.financialSummary!.totalDepositHolding,
          )
        : baseRoomKpis;

    final donutSlices = _donutMode == 'room'
        ? RevenueCalculator.computeDonutByRoomType(
            bookings: bookings,
            rooms: rooms,
          )
        : RevenueCalculator.computeDonutByPaymentMethod(
            historical.confirmedTransactions,
          );

    return LuxuryRefreshIndicator(
      onRefresh: () => ref.read(adminNotificationsProvider.notifier).manualSync(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!hasDashboardAccess)
              const _EmptyPermissionCard()
            else if (isInitialLoading)
              const LuxuryDashboardShimmer(
                key: Key('admin_dashboard_shimmer'),
              )
            else if (initialError != null)
              LuxuryErrorRetryCard(
                key: const Key('admin_dashboard_error'),
                buttonKey: const Key('admin_dashboard_retry_btn'),
                title: 'Không thể tải dữ liệu Tổng quan',
                message: initialError,
                onRetry: () =>
                    ref.read(adminNotificationsProvider.notifier).manualSync(),
              )
            else ...[
              if (canViewRev) ...[
                _RevenueToolbarCard(
                  yearFilter: _yearFilter,
                  periodFilter: _periodFilter,
                  isExporting: _isExporting,
                  onYearChanged: (v) => setState(() => _yearFilter = v),
                  onPeriodChanged: (v) => setState(() => _periodFilter = v),
                  onExportExcel: () => _handleExportExcel(
                    historical: historical,
                    bookings: bookings,
                    transactions: transactions,
                    canViewRev: canViewRev,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (canViewRev || canViewKpi) ...[
                _FinancialKpiGrid(
                  canViewRev: canViewRev,
                  canViewKpi: canViewKpi,
                  summary: summary,
                ),
                const SizedBox(height: 16),
                _RoomStatusKpiGrid(
                  canViewRev: canViewRev,
                  canViewKpi: canViewKpi,
                  kpis: roomKpis,
                ),
                const SizedBox(height: 16),
              ],
              if (canViewRev) ...[
                _RevenueTrendChartCard(
                  historical: historical,
                  yearFilter: _yearFilter,
                  periodFilter: _periodFilter,
                ),
                const SizedBox(height: 16),
                _RevenueDonutChartCard(
                  donutMode: _donutMode,
                  slices: donutSlices,
                  onModeChanged: (mode) => setState(() => _donutMode = mode),
                ),
                const SizedBox(height: 16),
                _RevenueMatrixCard(
                  matrix: matrix,
                  isExporting: _isExporting,
                  onExportExcel: () => _handleExportExcel(
                    historical: historical,
                    bookings: bookings,
                    transactions: transactions,
                    canViewRev: canViewRev,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (canManageBookings)
                _RecentBookingsCard(
                  bookings: bookings,
                  canViewRev: canViewRev,
                  onViewAll: () =>
                      widget.onNavigateTab(AdminTabIds.bookingsManagement),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleExportExcel({
    required HistoricalRevenueData historical,
    required List<BookingModel> bookings,
    required List<dynamic> transactions,
    required bool canViewRev,
  }) async {
    if (!canViewRev) {
      ToastHelper.error(
        context,
        'Tài khoản không có quyền trích xuất dữ liệu doanh thu.',
        title: 'Từ chối quyền hạn',
      );
      return;
    }
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final txs = ref.read(transactionsProvider).transactions;
      final path = await ref.read(excelExportServiceProvider).exportAndShare(
            historicalRevenue: historical,
            bookings: bookings,
            transactions: txs,
            mode: 'summary',
          );
      if (!mounted) return;
      final fileName = path.split('/').last;
      ToastHelper.success(
        context,
        'Đã tạo tệp báo cáo: $fileName',
        title: 'Xuất Excel Thành Công',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        e.message,
        title: 'Xuất Excel thất bại',
      );
    } catch (_) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        'Không thể xuất tệp Excel lúc này. Vui lòng thử lại sau.',
        title: 'Xuất Excel thất bại',
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }
}

class _RevenueToolbarCard extends StatelessWidget {
  const _RevenueToolbarCard({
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

class _FinancialKpiGrid extends StatelessWidget {
  const _FinancialKpiGrid({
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
          label: 'Tổng Doanh Thu Thuần',
          value: CurrencyFormatter.formatVND(summary.totalRevenue),
          subtitle: 'Lũy kế theo bộ lọc',
          badgeText: summary.yoyGrowthText,
          accentColor: AppColors.goldDark,
          iconBgColor: AppColors.goldLight,
          icon: Icons.monetization_on_outlined,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_room_vs_service'),
          label: 'Tiền Phòng vs Dịch Vụ',
          value: CurrencyFormatter.formatVND(summary.roomRevenue),
          subtitle:
              'Dịch vụ & Minibar: ${CurrencyFormatter.formatVND(summary.serviceRevenue)} ($servicePct%)',
          accentColor: AppColors.info,
          iconBgColor: AppColors.infoLight,
          icon: Icons.apartment_rounded,
        ),
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_nights_occ'),
          label: 'Số Đêm Phòng & Lấp Đầy',
          value: '${CurrencyFormatter.formatNumber(summary.totalNights)} Đêm',
          subtitle: 'Tỷ lệ lấp đầy TB: ${summary.avgOcc}%',
          accentColor: AppColors.emeraldAction,
          iconBgColor: AppColors.successLight,
          icon: Icons.bed_rounded,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_adr_revpar'),
          label: 'Chỉ Số ADR & RevPAR',
          value: 'ADR: ${CurrencyFormatter.formatVND(summary.adr)}',
          subtitle: 'RevPAR: ${CurrencyFormatter.formatVND(summary.revPar)} / phòng',
          accentColor: AppColors.purpleDark,
          iconBgColor: AppColors.purpleLight,
          icon: Icons.pie_chart_outline_rounded,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_deposit_settled'),
          label: 'Dòng Tiền Cọc & Thực Thu',
          value: 'Cọc: ${CurrencyFormatter.formatVND(summary.depositCollected)}',
          subtitle:
              'Thực thu thanh toán: ${CurrencyFormatter.formatVND(summary.settledRevenue)}',
          accentColor: AppColors.warningDark,
          iconBgColor: AppColors.warningLight,
          icon: Icons.account_balance_wallet_outlined,
        ),
    ];

    if (cards.isEmpty) return const SizedBox.shrink();
    return _ResponsiveKpiLayout(cards: cards);
  }
}

class _RoomStatusKpiGrid extends StatelessWidget {
  const _RoomStatusKpiGrid({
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
          label: 'Tổng Số Phòng',
          value: '${kpis.totalRooms}',
          subtitle: 'Hệ thống phòng lưu trú',
          accentColor: AppColors.infoDark,
          iconBgColor: AppColors.infoLight,
          icon: Icons.domain_rounded,
        ),
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_available_rooms'),
          label: 'Phòng Đang Trống',
          value: '${kpis.availableRooms}',
          subtitle: '${kpis.reservedRooms} phòng đang chờ nhận',
          accentColor: AppColors.success,
          iconBgColor: AppColors.successLight,
          icon: Icons.meeting_room_outlined,
        ),
      if (canViewKpi)
        _KpiCard(
          key: const Key('kpi_occupied_rooms'),
          label: 'Phòng Đang Thuê',
          value: '${kpis.occupiedRooms}',
          subtitle: 'Tỷ lệ lấp đầy: ${kpis.occRate}%',
          accentColor: AppColors.danger,
          iconBgColor: AppColors.dangerLight,
          icon: Icons.how_to_reg_rounded,
        ),
      if (canViewRev)
        _KpiCard(
          key: const Key('kpi_total_collected'),
          label: 'Thực Thu Tiền Về',
          value: CurrencyFormatter.formatVND(kpis.totalCollected),
          subtitle:
              'Cọc đang giữ: ${CurrencyFormatter.formatVND(kpis.totalDepositHolding)}',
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

class _RevenueTrendChartCard extends StatelessWidget {
  const _RevenueTrendChartCard({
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

    return _SectionCard(
      title: 'Xu Hướng Doanh Thu 12 Tháng & So Sánh 3 Năm',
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
                      '${value.round()}Tr',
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
                        'T${targetMonths[idx]}',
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
                    '$year: ${spot.y.round()} Tr ₫',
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

class _RevenueDonutChartCard extends StatelessWidget {
  const _RevenueDonutChartCard({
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

    return _SectionCard(
      title: donutMode == 'room'
          ? 'Tỷ Trọng Theo Hạng Phòng'
          : 'Tỷ Trọng Theo Kênh Thanh Toán',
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
                label: const Text('Theo Hạng Phòng'),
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
                label: const Text('Theo Kênh Thanh Toán'),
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
            const Center(
              child: Text(
                'Chưa có dữ liệu thực tế',
                style: TextStyle(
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
                    ? '${slice.value.round()} đơn ($pct%)'
                    : '${CurrencyFormatter.formatVND(slice.value)} ($pct%)';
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
                          slice.label,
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

class _RevenueMatrixCard extends StatelessWidget {
  const _RevenueMatrixCard({
    required this.matrix,
    required this.isExporting,
    required this.onExportExcel,
  });

  final RevenueMatrixData matrix;
  final bool isExporting;
  final VoidCallback onExportExcel;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Bảng Ma Trận Doanh Thu 12 Tháng',
      icon: Icons.table_chart_outlined,
      trailing: TextButton.icon(
        onPressed: isExporting ? null : onExportExcel,
        icon: const Icon(Icons.download_rounded, size: 16),
        label: const Text('Xuất Excel'),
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
          columns: const [
            DataColumn(label: Text('Tháng', style: _headerStyle)),
            DataColumn(label: Text('2024 (₫)', style: _headerStyle)),
            DataColumn(label: Text('2025 (₫)', style: _headerStyle)),
            DataColumn(label: Text('2026 (₫)', style: _headerStyle)),
            DataColumn(label: Text('26 vs 25', style: _headerStyle)),
            DataColumn(label: Text('Đêm (26)', style: _headerStyle)),
            DataColumn(label: Text('Lấp đầy', style: _headerStyle)),
            DataColumn(label: Text('ADR (26)', style: _headerStyle)),
          ],
          rows: [
            for (final row in matrix.rows)
              DataRow(
                cells: [
                  DataCell(
                    Opacity(
                      opacity: row.isIncluded ? 1 : 0.45,
                      child: Text(
                        'Tháng ${row.month.toString().padLeft(2, '0')}',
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
                      child: Text('${row.nights2026} đêm'),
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
                const DataCell(
                  Text(
                    'TỔNG CỘNG CẢ NĂM',
                    style: TextStyle(fontWeight: FontWeight.w800),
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
                    '${CurrencyFormatter.formatNumber(matrix.grandNights2026)} đêm',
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

  static const TextStyle _headerStyle = TextStyle(
    color: AppColors.navyDark,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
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

class _RecentBookingsCard extends StatelessWidget {
  const _RecentBookingsCard({
    required this.bookings,
    required this.canViewRev,
    required this.onViewAll,
  });

  final List<BookingModel> bookings;
  final bool canViewRev;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final topFive = bookings.take(5).toList(growable: false);

    return _SectionCard(
      key: const Key('dashboard_recent_bookings_card'),
      title: 'Top 5 Đơn Đặt Phòng Mới Nhất',
      icon: Icons.receipt_long_rounded,
      trailing: TextButton(
        onPressed: onViewAll,
        child: const Text('Xem tất cả'),
      ),
      child: topFive.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Chưa có đơn đặt phòng nào.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < topFive.length; i++) ...[
                  if (i > 0) const Divider(height: 14),
                  _BookingSummaryRow(
                    booking: topFive[i],
                    canViewRev: canViewRev,
                  ),
                ],
              ],
            ),
    );
  }
}

class _BookingSummaryRow extends StatelessWidget {
  const _BookingSummaryRow({
    required this.booking,
    required this.canViewRev,
  });

  final BookingModel booking;
  final bool canViewRev;

  @override
  Widget build(BuildContext context) {
    final cccdText =
        booking.cccd?.trim().isNotEmpty == true ? booking.cccd! : '---';
    final hasPendingDeposit = booking.depositAmount > booking.paidAmount &&
        booking.status == BookingStatus.pendingCheckIn;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    booking.id,
                    style: const TextStyle(
                      color: AppColors.navyDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  StatusBadge.fromStatus(booking.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${booking.customerName} • Phòng ${booking.roomId}',
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'CCCD: $cccdText • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        if (canViewRev) ...[
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.formatVND(booking.totalAmount),
                style: const TextStyle(
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Cọc: ${CurrencyFormatter.formatVND(booking.paidAmount)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (hasPendingDeposit)
                Text(
                  'Chờ duyệt ${CurrencyFormatter.formatVND(booking.depositAmount)}',
                  style: const TextStyle(
                    color: AppColors.warningDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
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

class _EmptyPermissionCard extends StatelessWidget {
  const _EmptyPermissionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 36,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 8),
          Text(
            'Không có quyền hiển thị dữ liệu Tổng quan',
            style: TextStyle(
              color: AppColors.navyDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Vai trò hiện tại không có quyền xem KPI, doanh thu hoặc đặt phòng.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
