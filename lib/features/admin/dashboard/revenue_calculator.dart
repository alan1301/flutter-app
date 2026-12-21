import 'dart:math' as math;

import 'package:hotel_mobile_app/features/admin/dashboard/models/revenue_models.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/utils/revenue_history_builder.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/financial_summary_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

export 'package:hotel_mobile_app/features/admin/dashboard/models/revenue_models.dart';

/// Revenue, occupancy, ADR, and multi-year comparison calculator for the admin dashboard.
abstract final class RevenueCalculator {
  static const List<int> _roomPalette = [
    0xFF0F5132,
    0xFF0284C7,
    0xFF8B5CF6,
    0xFF10B981,
    0xFFF59E0B,
    0xFFEC4899,
  ];

  static const List<int> _paymentPalette = [
    0xFF10B981,
    0xFF3B82F6,
    0xFFF59E0B,
    0xFF8B5CF6,
  ];

  /// Actual calendar days in `(year, month)`.
  static int daysInMonth(int year, int month) =>
      RevenueHistoryBuilder.daysInMonth(year, month);

  /// Builds [HistoricalRevenueData] from server-aggregated [FinancialSummaryModel].
  static HistoricalRevenueData fromFinancialSummary(
    FinancialSummaryModel summary, {
    required int roomCount,
    List<TransactionModel> confirmedTransactions = const [],
  }) =>
      RevenueHistoryBuilder.fromFinancialSummary(
        summary,
        roomCount: roomCount,
        confirmedTransactions: confirmedTransactions,
      );

  /// Aggregates historical monthly revenue, occupancy, and ADR from transactions, bookings, and rooms.
  static HistoricalRevenueData buildDynamicHistoricalRevenue({
    required List<TransactionModel> transactions,
    required List<BookingModel> bookings,
    required List<RoomModel> rooms,
  }) =>
      RevenueHistoryBuilder.buildDynamicHistoricalRevenue(
        transactions: transactions,
        bookings: bookings,
        rooms: rooms,
      );

  /// Resolves target month numbers `[1..12]` for [periodFilter] (`ALL`, `Q1`..`Q4`).
  static List<int> targetMonthsForPeriod(String periodFilter) {
    return switch (periodFilter) {
      RevenuePeriodFilter.q1 => const [1, 2, 3],
      RevenuePeriodFilter.q2 => const [4, 5, 6],
      RevenuePeriodFilter.q3 => const [7, 8, 9],
      RevenuePeriodFilter.q4 => const [10, 11, 12],
      _ => const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    };
  }

  /// Computes filtered 3-year KPIs by year and quarter.
  static RevenueSummary computeSummary({
    required HistoricalRevenueData historical,
    String yearFilter = RevenueYearFilter.y2026,
    String periodFilter = RevenuePeriodFilter.all,
    int? roomCount,
  }) {
    final targetMonths = targetMonthsForPeriod(periodFilter);
    final safeRooms = (roomCount != null && roomCount > 0)
        ? roomCount
        : (historical.roomCount > 0 ? historical.roomCount : 1);

    double totalRev = 0;
    double totalRoomRev = 0;
    double totalServiceRev = 0;
    int totalNights = 0;
    double totalDeposit = 0;
    int totalAvailableRoomNights = 0;

    double filtered24 = 0;
    double filtered25 = 0;
    double filtered26 = 0;

    for (final m in targetMonths) {
      final d24 =
          historical.findMonth(2024, m) ?? MonthlyRevenueItem(year: 2024, month: m);
      final d25 =
          historical.findMonth(2025, m) ?? MonthlyRevenueItem(year: 2025, month: m);
      final d26 =
          historical.findMonth(2026, m) ?? MonthlyRevenueItem(year: 2026, month: m);

      filtered24 += d24.total;
      filtered25 += d25.total;
      filtered26 += d26.total;

      if (yearFilter == RevenueYearFilter.all) {
        totalRev += d24.total + d25.total + d26.total;
        totalRoomRev += d24.roomRevenue + d25.roomRevenue + d26.roomRevenue;
        totalServiceRev +=
            d24.serviceRevenue + d25.serviceRevenue + d26.serviceRevenue;
        totalNights += d24.nights + d25.nights + d26.nights;
        totalDeposit +=
            d24.depositCollected + d25.depositCollected + d26.depositCollected;
        totalAvailableRoomNights += safeRooms *
            (daysInMonth(2024, m) +
                daysInMonth(2025, m) +
                daysInMonth(2026, m));
      } else {
        final selectedYear = switch (yearFilter) {
          RevenueYearFilter.y2024 => 2024,
          RevenueYearFilter.y2025 => 2025,
          _ => 2026,
        };
        final d = switch (yearFilter) {
          RevenueYearFilter.y2024 => d24,
          RevenueYearFilter.y2025 => d25,
          _ => d26,
        };
        totalRev += d.total;
        totalRoomRev += d.roomRevenue;
        totalServiceRev += d.serviceRevenue;
        totalNights += d.nights;
        totalDeposit += d.depositCollected;
        totalAvailableRoomNights += safeRooms * daysInMonth(selectedYear, m);
      }
    }

    final yoy = _computeYoyGrowth(
      yearFilter: yearFilter,
      filtered24: filtered24,
      filtered25: filtered25,
      filtered26: filtered26,
    );

    final avgOcc = totalAvailableRoomNights > 0
        ? math.min(
            100,
            ((totalNights / totalAvailableRoomNights) * 100).round(),
          )
        : 0;
    final adr = totalNights > 0 ? (totalRoomRev / totalNights).round() : 0;
    final revPar = totalAvailableRoomNights > 0
        ? (totalRoomRev / totalAvailableRoomNights).round()
        : 0;
    final settled = math.max(0.0, totalRev - totalDeposit);

    return RevenueSummary(
      totalRevenue: totalRev,
      roomRevenue: totalRoomRev,
      serviceRevenue: totalServiceRev,
      depositCollected: totalDeposit,
      settledRevenue: settled,
      totalNights: totalNights,
      avgOcc: avgOcc,
      adr: adr,
      revPar: revPar,
      filtered2024: filtered24,
      filtered2025: filtered25,
      filtered2026: filtered26,
      yoyGrowthPercent: yoy.percent,
      yoyGrowthText: yoy.text,
    );
  }

  /// Computes the 12-month comparison matrix and yearly totals.
  static RevenueMatrixData computeMatrix({
    required HistoricalRevenueData historical,
    String periodFilter = RevenuePeriodFilter.all,
  }) {
    final includedMonths = targetMonthsForPeriod(periodFilter).toSet();
    final rows = <RevenueMatrixRow>[];

    double grand24 = 0;
    double grand25 = 0;
    double grand26 = 0;
    double grandRoom26 = 0;
    int grandNights26 = 0;
    int grandOccSum26 = 0;

    for (var m = 1; m <= 12; m++) {
      final d24 =
          historical.findMonth(2024, m) ?? MonthlyRevenueItem(year: 2024, month: m);
      final d25 =
          historical.findMonth(2025, m) ?? MonthlyRevenueItem(year: 2025, month: m);
      final d26 =
          historical.findMonth(2026, m) ?? MonthlyRevenueItem(year: 2026, month: m);

      grand24 += d24.total;
      grand25 += d25.total;
      grand26 += d26.total;
      grandRoom26 += d26.roomRevenue;
      grandNights26 += d26.nights;
      grandOccSum26 += d26.occ;

      final g25vs24 =
          d24.total > 0 ? ((d25.total - d24.total) / d24.total) * 100 : null;
      final g26vs25 =
          d25.total > 0 ? ((d26.total - d25.total) / d25.total) * 100 : null;

      rows.add(
        RevenueMatrixRow(
          month: m,
          rev2024: d24.total,
          rev2025: d25.total,
          rev2026: d26.total,
          growth25vs24: g25vs24,
          growth26vs25: g26vs25,
          nights2026: d26.nights,
          occ2026: d26.occ,
          adr2026: d26.adr,
          isIncluded: includedMonths.contains(m),
        ),
      );
    }

    final grandGrowth25vs24 =
        grand24 > 0 ? ((grand25 - grand24) / grand24) * 100 : null;
    final grandGrowth26vs25 =
        grand25 > 0 ? ((grand26 - grand25) / grand25) * 100 : null;
    final grandAdr26 =
        grandNights26 > 0 ? (grandRoom26 / grandNights26).round() : 0;
    final grandOcc26 = (grandOccSum26 / 12).round();

    return RevenueMatrixData(
      rows: List<RevenueMatrixRow>.unmodifiable(rows),
      grand2024: grand24,
      grand2025: grand25,
      grand2026: grand26,
      grandGrowth25vs24: grandGrowth25vs24,
      grandGrowth26vs25: grandGrowth26vs25,
      grandNights2026: grandNights26,
      grandOcc2026: grandOcc26,
      grandAdr2026: grandAdr26,
    );
  }

  /// Aggregates booking counts per room type for the Donut chart (`donutMode == 'room'`).
  static List<DonutSlice> computeDonutByRoomType({
    required List<BookingModel> bookings,
    required List<RoomModel> rooms,
  }) {
    final roomById = <String, RoomModel>{
      for (final r in rooms) r.id: r,
    };
    final counts = <String, int>{};

    for (final b in bookings) {
      final room = roomById[b.roomId];
      final type = room != null
          ? (room.type.trim().isNotEmpty ? room.type.trim() : room.name)
          : (b.roomName?.trim().isNotEmpty == true
              ? b.roomName!.trim()
              : 'Hạng phòng khác');
      counts[type] = (counts[type] ?? 0) + 1;
    }

    var idx = 0;
    return counts.entries.map((entry) {
      final color = _roomPalette[idx % _roomPalette.length];
      idx++;
      return DonutSlice(
        label: entry.key,
        value: entry.value.toDouble(),
        colorValue: color,
      );
    }).toList(growable: false);
  }

  /// Aggregates confirmed transaction totals per payment channel (`donutMode == 'payment'`).
  static List<DonutSlice> computeDonutByPaymentMethod(
    List<TransactionModel> confirmedTransactions,
  ) {
    final totals = <String, double>{};

    for (final t in confirmedTransactions) {
      if (!t.isConfirmedTransaction) continue;
      final method =
          t.method.trim().isNotEmpty ? t.method.trim() : PaymentMethod.vietQr;
      totals[method] = (totals[method] ?? 0) + t.amount;
    }

    if (totals.values.every((v) => v <= 0)) {
      return const [];
    }

    var idx = 0;
    return totals.entries.map((entry) {
      final color = _paymentPalette[idx % _paymentPalette.length];
      idx++;
      return DonutSlice(
        label: entry.key,
        value: entry.value,
        colorValue: color,
      );
    }).toList(growable: false);
  }

  /// Computes quick room status counts and cash-collected KPIs.
  static RoomStatusKpiSummary computeRoomStatusKpis({
    required List<RoomModel> rooms,
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
  }) {
    final totalRooms = rooms.length;
    final availableRooms =
        rooms.where((r) => r.status == RoomStatus.available).length;
    final occupiedRooms =
        rooms.where((r) => r.status == RoomStatus.occupied).length;
    final reservedRooms =
        rooms.where((r) => r.status == RoomStatus.reserved).length;
    final cleaningRooms =
        rooms.where((r) => r.status == RoomStatus.cleaning).length;

    final occRate =
        totalRooms > 0 ? ((occupiedRooms / totalRooms) * 100).round() : 0;

    final totalCollected = transactions
        .where((tx) => tx.isConfirmedTransaction)
        .fold<double>(0.0, (sum, tx) => sum + tx.amount);

    final totalDepositHolding = bookings
        .where(
          (b) =>
              b.status == BookingStatus.pendingCheckIn ||
              b.status == BookingStatus.checkedIn,
        )
        .fold<double>(0.0, (sum, b) => sum + b.paidAmount);

    return RoomStatusKpiSummary(
      totalRooms: totalRooms,
      availableRooms: availableRooms,
      occupiedRooms: occupiedRooms,
      reservedRooms: reservedRooms,
      cleaningRooms: cleaningRooms,
      occRate: occRate,
      totalCollected: totalCollected,
      totalDepositHolding: totalDepositHolding,
    );
  }

  static ({double? percent, String text}) _computeYoyGrowth({
    required String yearFilter,
    required double filtered24,
    required double filtered25,
    required double filtered26,
  }) {
    if (yearFilter == RevenueYearFilter.y2024) {
      return (percent: null, text: 'Năm Cơ Sở');
    }
    if (yearFilter == RevenueYearFilter.y2025) {
      if (filtered24 <= 0) {
        return (percent: null, text: 'Chưa có dữ liệu năm trước');
      }
      final pct = ((filtered25 - filtered24) / filtered24) * 100;
      final formatted = pct.toStringAsFixed(1);
      final prefix = double.parse(formatted) >= 0 ? '+' : '';
      return (percent: pct, text: '$prefix$formatted% vs 2024');
    }
    if (yearFilter == RevenueYearFilter.y2026) {
      if (filtered25 <= 0) {
        return (percent: null, text: 'Dữ liệu thực tế 2026');
      }
      final pct = ((filtered26 - filtered25) / filtered25) * 100;
      final formatted = pct.toStringAsFixed(1);
      final prefix = double.parse(formatted) >= 0 ? '+' : '';
      return (percent: pct, text: '$prefix$formatted% YoY');
    }

    if (filtered24 > 0) {
      final pct = ((filtered26 - filtered24) / filtered24) * 100;
      final formatted = pct.toStringAsFixed(1);
      final prefix = double.parse(formatted) >= 0 ? '+' : '';
      return (percent: pct, text: '$prefix$formatted% Lũy Kế');
    }
    return (percent: null, text: 'Tổng Hợp 3 Năm');
  }
}
