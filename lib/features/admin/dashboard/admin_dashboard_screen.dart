import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/excel_export_service.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/dashboard_kpi_grids.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/dashboard_toolbar.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/recent_bookings_card.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/revenue_charts_cards.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/widgets/revenue_matrix_card.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Multi-year Revenue Analytics, KPIs, fl_chart visualizations, 12-month matrix, and Excel export.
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
  String _yearFilter = DateTime.now().year.toString();
  String _periodFilter = RevenuePeriodFilter.all;
  String _roomTypeFilter = 'ALL';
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
    final canManageFinances =
        adminCtx.checkPermission(PermissionKeys.manageFinances);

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
    final availableYears = RevenueCalculator.resolveAvailableYears(
      monthly: historical.monthly,
      transactions: transactions,
      bookings: bookings,
    );
    final effectiveYearFilter = _yearFilter == RevenueYearFilter.all ||
            availableYears.contains(int.tryParse(_yearFilter))
        ? _yearFilter
        : availableYears.last.toString();

    final summary = RevenueCalculator.computeSummary(
      historical: historical,
      yearFilter: effectiveYearFilter,
      periodFilter: _periodFilter,
      roomCount: rooms.length,
      availableYears: availableYears,
    );
    final matrix = RevenueCalculator.computeMatrix(
      historical: historical,
      periodFilter: _periodFilter,
      availableYears: availableYears,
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
            pendingDepositConfirmationCount:
                txState.financialSummary!.pendingDepositConfirmationCount,
            pendingTransactionCount:
                txState.financialSummary!.pendingTransactionCount,
          )
        : baseRoomKpis;

    final donutSlices = _donutMode == 'room'
        ? RevenueCalculator.computeDonutByRoomType(
            bookings: bookings,
            rooms: rooms,
            roomTypeFilter: _roomTypeFilter,
          )
        : (txState.financialSummary != null
            ? RevenueCalculator.computeDonutByPaymentMethodFromSummary(
                txState.financialSummary!,
              )
            : RevenueCalculator.computeDonutByPaymentMethod(
                historical.confirmedTransactions,
              ));

    final hasPendingReconciliation =
        roomKpis.pendingDepositConfirmationCount > 0 ||
            roomKpis.pendingTransactionCount > 0;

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
                title: context.tr(
                  'Không thể tải dữ liệu Tổng quan',
                  'Unable to load overview data',
                ),
                message: initialError,
                onRetry: () =>
                    ref.read(adminNotificationsProvider.notifier).manualSync(),
              )
            else ...[
              if (canViewRev) ...[
                DashboardRevenueToolbarCard(
                  yearFilter: effectiveYearFilter,
                  periodFilter: _periodFilter,
                  availableYears: availableYears,
                  roomTypeFilter: _roomTypeFilter,
                  isExporting: _isExporting,
                  onYearChanged: (v) => setState(() => _yearFilter = v),
                  onPeriodChanged: (v) => setState(() => _periodFilter = v),
                  onRoomTypeChanged: (v) => setState(() => _roomTypeFilter = v),
                  onExportExcel: () => _handleExportExcel(
                    historical: historical,
                    bookings: bookings,
                    transactions: transactions,
                    availableYears: availableYears,
                    canViewRev: canViewRev,
                    mode: 'summary',
                  ),
                  onExportDetailedExcel: () => _handleExportExcel(
                    historical: historical,
                    bookings: bookings,
                    transactions: transactions,
                    availableYears: availableYears,
                    canViewRev: canViewRev,
                    mode: 'detailed',
                  ),
                ),
                const SizedBox(height: 16),
                if (hasPendingReconciliation) ...[
                  Container(
                    key: const Key('dashboard_pending_reconciliation_banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.warningDark,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Có ${roomKpis.pendingDepositConfirmationCount} đơn chờ xác nhận cọc • ${roomKpis.pendingTransactionCount} giao dịch chờ duyệt tại Sổ quỹ.',
                              '${roomKpis.pendingDepositConfirmationCount} bookings awaiting deposit check • ${roomKpis.pendingTransactionCount} pending ledger transactions.',
                            ),
                            style: const TextStyle(
                              color: AppColors.warningDark,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => widget.onNavigateTab(
                            canManageFinances
                                ? AdminTabIds.financialLedger
                                : AdminTabIds.bookingsManagement,
                          ),
                          child: Text(
                            canManageFinances
                                ? context.tr('Sổ quỹ', 'Ledger')
                                : context.tr('Đơn đặt', 'Bookings'),
                            style: const TextStyle(
                              color: AppColors.warningDark,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
              if (canViewRev || canViewKpi) ...[
                DashboardFinancialKpiGrid(
                  canViewRev: canViewRev,
                  canViewKpi: canViewKpi,
                  summary: summary,
                ),
                const SizedBox(height: 16),
                DashboardRoomStatusKpiGrid(
                  canViewRev: canViewRev,
                  canViewKpi: canViewKpi,
                  kpis: roomKpis,
                ),
                const SizedBox(height: 16),
              ],
              if (canViewRev) ...[
                RevenueTrendChartCard(
                  historical: historical,
                  yearFilter: effectiveYearFilter,
                  periodFilter: _periodFilter,
                  availableYears: availableYears,
                ),
                const SizedBox(height: 16),
                RevenueDonutChartCard(
                  donutMode: _donutMode,
                  slices: donutSlices,
                  onModeChanged: (mode) => setState(() => _donutMode = mode),
                ),
                const SizedBox(height: 16),
                RevenueMatrixCard(
                  matrix: matrix,
                  isExporting: _isExporting,
                  onExportExcel: () => _handleExportExcel(
                    historical: historical,
                    bookings: bookings,
                    transactions: transactions,
                    availableYears: availableYears,
                    canViewRev: canViewRev,
                    mode: 'summary',
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (canManageBookings)
                RecentBookingsCard(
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
    required List<int> availableYears,
    required bool canViewRev,
    String mode = 'summary',
  }) async {
    if (!canViewRev) {
      ToastHelper.error(
        context,
        context.tr(
          'Tài khoản không có quyền trích xuất dữ liệu doanh thu.',
          'Your account does not have permission to export revenue data.',
        ),
        title: context.tr('Từ chối quyền hạn', 'Permission denied'),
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
            availableYears: availableYears,
            mode: mode,
            isEn: context.isEn,
          );
      if (!mounted) return;
      final fileName = path.split('/').last;
      ToastHelper.success(
        context,
        context.tr(
          'Đã tạo tệp báo cáo: $fileName',
          'Report created: $fileName',
        ),
        title: context.tr('Xuất Excel Thành Công', 'Excel Export Complete'),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        e.message,
        title: context.tr('Xuất Excel thất bại', 'Excel export failed'),
      );
    } catch (_) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        context.tr(
          'Không thể xuất tệp Excel lúc này. Vui lòng thử lại sau.',
          'Unable to export the Excel file right now. Please try again later.',
        ),
        title: context.tr('Xuất Excel thất bại', 'Excel export failed'),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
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
      child: Column(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 36,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Không có quyền hiển thị dữ liệu Tổng quan',
              'No permission to view Overview data',
            ),
            style: const TextStyle(
              color: AppColors.navyDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'Vai trò hiện tại không có quyền xem KPI, doanh thu hoặc đặt phòng.',
              'Your current role does not have access to KPI, revenue, or bookings.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
