import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Filter options for dashboard reporting years.
abstract final class RevenueYearFilter {
  static const String all = 'ALL';
  static const String y2026 = '2026';
  static const String y2025 = '2025';
  static const String y2024 = '2024';

  static const List<String> options = [all, y2026, y2025, y2024];
}

/// Filter options for dashboard reporting quarters.
abstract final class RevenuePeriodFilter {
  static const String all = 'ALL';
  static const String q1 = 'Q1';
  static const String q2 = 'Q2';
  static const String q3 = 'Q3';
  static const String q4 = 'Q4';

  static const List<String> options = [all, q1, q2, q3, q4];
}

/// Monthly aggregated revenue and occupancy metrics.
@immutable
class MonthlyRevenueItem {
  const MonthlyRevenueItem({
    required this.year,
    required this.month,
    this.roomRevenue = 0,
    this.serviceRevenue = 0,
    this.depositCollected = 0,
    this.total = 0,
    this.nights = 0,
    this.occ = 0,
    this.bookings = 0,
    this.adr = 0,
    this.txCount = 0,
  });

  final int year;
  final int month;
  final double roomRevenue;
  final double serviceRevenue;
  final double depositCollected;
  final double total;
  final int nights;
  final int occ;
  final int bookings;
  final int adr;
  final int txCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyRevenueItem &&
        other.year == year &&
        other.month == month &&
        other.roomRevenue == roomRevenue &&
        other.serviceRevenue == serviceRevenue &&
        other.depositCollected == depositCollected &&
        other.total == total &&
        other.nights == nights &&
        other.occ == occ &&
        other.bookings == bookings &&
        other.adr == adr &&
        other.txCount == txCount;
  }

  @override
  int get hashCode => Object.hash(
        year,
        month,
        roomRevenue,
        serviceRevenue,
        depositCollected,
        total,
        nights,
        occ,
        bookings,
        adr,
        txCount,
      );
}

/// Full multi-year historical revenue output from `buildDynamicHistoricalRevenue`.
@immutable
class HistoricalRevenueData {
  const HistoricalRevenueData({
    required this.monthly,
    required this.confirmedTransactions,
    this.roomCount = 0,
  });

  const HistoricalRevenueData.empty()
      : monthly = const [],
        confirmedTransactions = const [],
        roomCount = 0;

  final List<MonthlyRevenueItem> monthly;
  final List<TransactionModel> confirmedTransactions;
  final int roomCount;

  MonthlyRevenueItem? findMonth(int year, int month) {
    for (final item in monthly) {
      if (item.year == year && item.month == month) {
        return item;
      }
    }
    return null;
  }
}

/// Filtered KPI summary for revenue, bookings, occupancy, and ADR.
@immutable
class RevenueSummary {
  const RevenueSummary({
    required this.totalRevenue,
    required this.roomRevenue,
    required this.serviceRevenue,
    required this.depositCollected,
    required this.settledRevenue,
    required this.totalNights,
    required this.avgOcc,
    required this.adr,
    required this.revPar,
    required this.filtered2024,
    required this.filtered2025,
    required this.filtered2026,
    required this.yoyGrowthPercent,
    required this.yoyGrowthText,
    this.availableYears = const [2024, 2025, 2026],
    this.focusYear = 2026,
    this.prevFocusYear = 2025,
    this.filteredByYear = const {},
  });

  final double totalRevenue;
  final double roomRevenue;
  final double serviceRevenue;
  final double depositCollected;
  final double settledRevenue;
  final int totalNights;
  final int avgOcc;
  final int adr;
  final int revPar;
  final double filtered2024;
  final double filtered2025;
  final double filtered2026;
  final double? yoyGrowthPercent;
  final String yoyGrowthText;
  final List<int> availableYears;
  final int focusYear;
  final int prevFocusYear;
  final Map<int, double> filteredByYear;

  double revenueForYear(int year) {
    if (filteredByYear.containsKey(year)) return filteredByYear[year]!;
    return switch (year) {
      2024 => filtered2024,
      2025 => filtered2025,
      2026 => filtered2026,
      _ => 0.0,
    };
  }
}

/// Single monthly row in the multi-year comparison matrix table.
@immutable
class RevenueMatrixRow {
  const RevenueMatrixRow({
    required this.month,
    required this.rev2024,
    required this.rev2025,
    required this.rev2026,
    required this.growth25vs24,
    required this.growth26vs25,
    required this.nights2026,
    required this.occ2026,
    required this.adr2026,
    required this.isIncluded,
    this.byYear = const {},
    this.growthFocusVsPrev,
    this.nightsFocus,
    this.occFocus,
    this.adrFocus,
  });

  final int month;
  final double rev2024;
  final double rev2025;
  final double rev2026;
  final double? growth25vs24;
  final double? growth26vs25;
  final int nights2026;
  final int occ2026;
  final int adr2026;
  final bool isIncluded;
  final Map<int, double> byYear;
  final double? growthFocusVsPrev;
  final int? nightsFocus;
  final int? occFocus;
  final int? adrFocus;

  double revenueForYear(int year) {
    if (byYear.containsKey(year)) return byYear[year]!;
    return switch (year) {
      2024 => rev2024,
      2025 => rev2025,
      2026 => rev2026,
      _ => 0.0,
    };
  }

  double? get effectiveGrowthFocusVsPrev => growthFocusVsPrev ?? growth26vs25;
  int get effectiveNightsFocus => nightsFocus ?? nights2026;
  int get effectiveOccFocus => occFocus ?? occ2026;
  int get effectiveAdrFocus => adrFocus ?? adr2026;
}

/// Complete 12-month matrix and grand totals across available years.
@immutable
class RevenueMatrixData {
  const RevenueMatrixData({
    required this.rows,
    required this.grand2024,
    required this.grand2025,
    required this.grand2026,
    required this.grandGrowth25vs24,
    required this.grandGrowth26vs25,
    required this.grandNights2026,
    required this.grandOcc2026,
    required this.grandAdr2026,
    this.availableYears = const [2024, 2025, 2026],
    this.focusYear = 2026,
    this.prevFocusYear = 2025,
    this.grandByYear = const {},
    this.grandGrowthFocusVsPrev,
    this.grandNightsFocus,
    this.grandOccFocus,
    this.grandAdrFocus,
  });

  final List<RevenueMatrixRow> rows;
  final double grand2024;
  final double grand2025;
  final double grand2026;
  final double? grandGrowth25vs24;
  final double? grandGrowth26vs25;
  final int grandNights2026;
  final int grandOcc2026;
  final int grandAdr2026;
  final List<int> availableYears;
  final int focusYear;
  final int prevFocusYear;
  final Map<int, double> grandByYear;
  final double? grandGrowthFocusVsPrev;
  final int? grandNightsFocus;
  final int? grandOccFocus;
  final int? grandAdrFocus;

  double grandForYear(int year) {
    if (grandByYear.containsKey(year)) return grandByYear[year]!;
    return switch (year) {
      2024 => grand2024,
      2025 => grand2025,
      2026 => grand2026,
      _ => 0.0,
    };
  }

  double? get effectiveGrandGrowthFocusVsPrev =>
      grandGrowthFocusVsPrev ?? grandGrowth26vs25;
  int get effectiveGrandNightsFocus => grandNightsFocus ?? grandNights2026;
  int get effectiveGrandOccFocus => grandOccFocus ?? grandOcc2026;
  int get effectiveGrandAdrFocus => grandAdrFocus ?? grandAdr2026;
}

/// Single slice for the Dashboard DonutChart.
@immutable
class DonutSlice {
  const DonutSlice({
    required this.label,
    required this.value,
    required this.colorValue,
  });

  final String label;
  final double value;
  final int colorValue;
}

/// Operational room status and cashflow snapshot.
@immutable
class RoomStatusKpiSummary {
  const RoomStatusKpiSummary({
    required this.totalRooms,
    required this.availableRooms,
    required this.occupiedRooms,
    required this.reservedRooms,
    required this.cleaningRooms,
    required this.occRate,
    required this.totalCollected,
    required this.totalDepositHolding,
    this.pendingDepositConfirmationCount = 0,
    this.pendingTransactionCount = 0,
  });

  final int totalRooms;
  final int availableRooms;
  final int occupiedRooms;
  final int reservedRooms;
  final int cleaningRooms;
  final int occRate;
  final double totalCollected;
  final double totalDepositHolding;
  final int pendingDepositConfirmationCount;
  final int pendingTransactionCount;
}
