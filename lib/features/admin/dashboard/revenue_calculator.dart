import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/financial_summary_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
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

/// Monthly aggregated revenue & occupancy metrics matching `RevenueModel.js`.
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

/// Filtered KPI summary corresponding to `DashboardView.jsx` lines 41-112.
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
}

/// Single monthly row in the 3-year comparison matrix table.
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
}

/// Complete 12-month matrix and grand totals for 2024–2026.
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

/// Operational room status and cashflow snapshot matching `DashboardView.jsx` lines 115-123.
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
  });

  final int totalRooms;
  final int availableRooms;
  final int occupiedRooms;
  final int reservedRooms;
  final int cleaningRooms;
  final int occRate;
  final double totalCollected;
  final double totalDepositHolding;
}

/// Pure Dart port of `project_fe/src/models/RevenueModel.js` and `DashboardView.jsx` analytics.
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
      DateTime(year, month + 1, 0).day;

  /// Builds [HistoricalRevenueData] from server-aggregated [FinancialSummaryModel] (`BUG-01`).
  static HistoricalRevenueData fromFinancialSummary(
    FinancialSummaryModel summary, {
    required int roomCount,
    List<TransactionModel> confirmedTransactions = const [],
  }) {
    final safeRoomCount = roomCount > 0 ? roomCount : 1;
    final monthly = summary.monthly.map((m) {
      final availNights = safeRoomCount * daysInMonth(m.year, m.month);
      final occ = availNights > 0
          ? math.min(100, ((m.nights / availNights) * 100).round())
          : 0;
      final adr = m.nights > 0 ? (m.roomRevenue / m.nights).round() : 0;
      return MonthlyRevenueItem(
        year: m.year,
        month: m.month,
        roomRevenue: m.roomRevenue,
        serviceRevenue: m.serviceRevenue,
        depositCollected: m.depositCollected,
        total: m.total,
        nights: m.nights,
        occ: occ,
        bookings: m.bookings,
        adr: adr,
        txCount: m.txCount,
      );
    }).toList(growable: false);

    return HistoricalRevenueData(
      monthly: List<MonthlyRevenueItem>.unmodifiable(monthly),
      confirmedTransactions: List<TransactionModel>.unmodifiable(
        confirmedTransactions,
      ),
      roomCount: safeRoomCount,
    );
  }

  /// Ports `buildDynamicHistoricalRevenue(transactions, bookings, rooms)` 1:1 from `RevenueModel.js`.
  static HistoricalRevenueData buildDynamicHistoricalRevenue({
    required List<TransactionModel> transactions,
    required List<BookingModel> bookings,
    required List<RoomModel> rooms,
  }) {
    final confirmedTxs = transactions
        .where((t) => t.isConfirmedTransaction)
        .toList(growable: false);
    if (confirmedTxs.isEmpty) {
      return const HistoricalRevenueData.empty();
    }

    final roomCount = rooms.length;
    final monthlyMap = <String, _MutableMonthlyBucket>{};

    for (final t in confirmedTxs) {
      final ym = _resolveTransactionYearMonth(t);
      if (ym == null) continue;
      final year = ym.year;
      final month = ym.month;
      final key = '$year-$month';

      final bucket = monthlyMap.putIfAbsent(
        key,
        () => _MutableMonthlyBucket(year: year, month: month),
      );

      final amount = t.amount;
      bucket.total += amount;
      bucket.txCount += 1;

      final tType = t.type.toLowerCase();
      if (tType.contains('cọc') || tType.contains('50%')) {
        bucket.depositCollected += amount;
      }

      if (tType.contains('dịch vụ') ||
          tType.contains('minibar') ||
          tType.contains('ẩm thực') ||
          tType.contains('spa')) {
        bucket.serviceRevenue += amount;
      } else {
        bucket.roomRevenue += amount;
      }
    }

    for (final b in bookings) {
      final checkInDate = _parseCheckInDate(b.checkIn);
      if (checkInDate == null) continue;
      final key = '${checkInDate.year}-${checkInDate.month}';
      final bucket = monthlyMap[key];
      if (bucket != null) {
        bucket.bookings += 1;
        bucket.nights += b.nights > 0 ? b.nights : 1;
      }
    }

    final existingYears =
        monthlyMap.values.map((x) => x.year).toSet().toList()..sort();
    if (existingYears.isEmpty) {
      existingYears.add(2026);
    }

    final fullMonthly = <MonthlyRevenueItem>[];
    for (final y in existingYears) {
      for (var m = 1; m <= 12; m++) {
        final maxNights = roomCount * daysInMonth(y, m);
        final item = monthlyMap['$y-$m'];
        if (item != null) {
          final occ = maxNights > 0
              ? math.min(100, ((item.nights / maxNights) * 100).round())
              : 0;
          final adr =
              item.nights > 0 ? (item.roomRevenue / item.nights).round() : 0;
          fullMonthly.add(
            MonthlyRevenueItem(
              year: y,
              month: m,
              roomRevenue: item.roomRevenue,
              serviceRevenue: item.serviceRevenue,
              depositCollected: item.depositCollected,
              total: item.total,
              nights: item.nights,
              occ: occ,
              bookings: item.bookings,
              adr: adr,
              txCount: item.txCount,
            ),
          );
        } else {
          fullMonthly.add(MonthlyRevenueItem(year: y, month: m));
        }
      }
    }

    return HistoricalRevenueData(
      monthly: List<MonthlyRevenueItem>.unmodifiable(fullMonthly),
      confirmedTransactions: confirmedTxs,
      roomCount: roomCount,
    );
  }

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

  /// Computes filtered 3-year KPIs matching `DashboardView.jsx` lines 35-112.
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

  /// Computes 12-month comparison matrix & yearly totals matching `DashboardView.jsx`.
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

  /// Computes quick room status & cash-collected KPIs matching `DashboardView.jsx` lines 115-123.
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

  static ({int year, int month})? _resolveTransactionYearMonth(
    TransactionModel t,
  ) {
    int? year = t.year;
    int? month = t.month;

    bool isMissing(int? y, int? m) => y == null || y <= 0 || m == null || m <= 0;

    final dateStr = t.date?.trim() ?? '';
    if (isMissing(year, month) && dateStr.isNotEmpty) {
      final datePart = dateStr.split(' ').first;
      final parts = datePart.split('/');
      if (parts.length == 3) {
        month = int.tryParse(parts[1]);
        year = int.tryParse(parts[2]);
      }
    }

    if (isMissing(year, month) && t.createdAtInstant != null) {
      final local = t.createdAtInstant!.toLocal();
      year = local.year;
      month = local.month;
    }

    if (year == null || month == null || year <= 0 || month < 1 || month > 12) {
      return null;
    }

    return (year: year, month: month);
  }

  static DateTime? _parseCheckInDate(String checkIn) {
    final trimmed = checkIn.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.contains('-')) {
      return DateTime.tryParse(trimmed);
    }

    if (trimmed.contains('/')) {
      final parts = trimmed.split(' ').first.split('/');
      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day != null && month != null && year != null) {
          return DateTime(year, month, day);
        }
      }
    }

    return null;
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

class _MutableMonthlyBucket {
  _MutableMonthlyBucket({required this.year, required this.month});

  final int year;
  final int month;
  double roomRevenue = 0;
  double serviceRevenue = 0;
  double depositCollected = 0;
  double total = 0;
  int nights = 0;
  int bookings = 0;
  int txCount = 0;
}
