import 'dart:math' as math;

import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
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

  /// Resolves the sorted list of reporting years from baseline `[y-2, y-1, y]`
  /// plus years present in [monthly], [transactions], and non-cancelled [bookings].
  static List<int> resolveAvailableYears({
    required List<MonthlyRevenueItem> monthly,
    List<TransactionModel> transactions = const [],
    List<BookingModel> bookings = const [],
    int? currentYear,
  }) {
    final anchor = currentYear ?? DateTime.now().year;
    final years = <int>{anchor - 2, anchor - 1, anchor};

    void addIfValid(int? y) {
      if (y != null && y >= 2000 && y <= 2100) {
        years.add(y);
      }
    }

    for (final item in monthly) {
      addIfValid(item.year);
    }

    for (final tx in transactions) {
      addIfValid(tx.year);
      final dateStr = tx.date?.trim() ?? '';
      if (dateStr.isNotEmpty) {
        final match = RegExp(r'\b(20\d{2})\b').firstMatch(dateStr);
        if (match != null) {
          addIfValid(int.tryParse(match.group(1)!));
        }
      }
      addIfValid(tx.createdAtInstant?.toLocal().year);
    }

    for (final b in bookings) {
      if (b.isCancelled || b.isExpiredHold) continue;
      addIfValid(DateFormatter.tryParseFlexible(b.checkIn)?.year);
      addIfValid(DateFormatter.tryParseFlexible(b.checkOut)?.year);
      addIfValid(b.createdAtInstant?.toLocal().year);
    }

    final sorted = years.toList()..sort();
    return List<int>.unmodifiable(sorted);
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

  /// Computes filtered multi-year KPIs by year and quarter.
  static RevenueSummary computeSummary({
    required HistoricalRevenueData historical,
    String yearFilter = RevenueYearFilter.y2026,
    String periodFilter = RevenuePeriodFilter.all,
    int? roomCount,
    List<int>? availableYears,
  }) {
    final years = (availableYears != null && availableYears.isNotEmpty)
        ? (List<int>.from(availableYears)..sort())
        : resolveAvailableYears(
            monthly: historical.monthly,
            transactions: historical.confirmedTransactions,
          );
    final parsedSelectedYear =
        yearFilter == RevenueYearFilter.all ? null : int.tryParse(yearFilter);
    final focusYear = parsedSelectedYear ?? years.last;
    final prevFocusYear = parsedSelectedYear != null
        ? parsedSelectedYear - 1
        : (years.length >= 2 ? years[years.length - 2] : years.last - 1);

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

    final filteredByYear = <int, double>{
      for (final y in years) y: 0.0,
    };
    double filtered24 = 0;
    double filtered25 = 0;
    double filtered26 = 0;

    for (final m in targetMonths) {
      for (final y in years) {
        final item =
            historical.findMonth(y, m) ?? MonthlyRevenueItem(year: y, month: m);
        filteredByYear[y] = (filteredByYear[y] ?? 0.0) + item.total;
        if (y == 2024) filtered24 += item.total;
        if (y == 2025) filtered25 += item.total;
        if (y == 2026) filtered26 += item.total;

        if (yearFilter == RevenueYearFilter.all) {
          totalRev += item.total;
          totalRoomRev += item.roomRevenue;
          totalServiceRev += item.serviceRevenue;
          totalNights += item.nights;
          totalDeposit += item.depositCollected;
          totalAvailableRoomNights += safeRooms * daysInMonth(y, m);
        }
      }

      if (yearFilter != RevenueYearFilter.all) {
        final selectedYear = parsedSelectedYear ?? years.last;
        final d = historical.findMonth(selectedYear, m) ??
            MonthlyRevenueItem(year: selectedYear, month: m);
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
      years: years,
      filteredByYear: filteredByYear,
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
      availableYears: List<int>.unmodifiable(years),
      focusYear: focusYear,
      prevFocusYear: prevFocusYear,
      filteredByYear: Map<int, double>.unmodifiable(filteredByYear),
    );
  }

  /// Computes the 12-month comparison matrix and yearly totals across [availableYears].
  static RevenueMatrixData computeMatrix({
    required HistoricalRevenueData historical,
    String periodFilter = RevenuePeriodFilter.all,
    List<int>? availableYears,
  }) {
    final years = (availableYears != null && availableYears.isNotEmpty)
        ? (List<int>.from(availableYears)..sort())
        : resolveAvailableYears(
            monthly: historical.monthly,
            transactions: historical.confirmedTransactions,
          );
    final focusYear = years.last;
    final prevFocusYear =
        years.length >= 2 ? years[years.length - 2] : years.last - 1;

    final includedMonths = targetMonthsForPeriod(periodFilter).toSet();
    final rows = <RevenueMatrixRow>[];

    final grandByYear = <int, double>{
      for (final y in years) y: 0.0,
    };
    double grand24 = 0;
    double grand25 = 0;
    double grand26 = 0;
    double grandRoom26 = 0;
    int grandNights26 = 0;
    int grandOccSum26 = 0;
    double grandRoomFocus = 0;
    int grandNightsFocus = 0;
    int grandOccSumFocus = 0;

    for (var m = 1; m <= 12; m++) {
      final byYear = <int, double>{};
      for (final y in years) {
        final item =
            historical.findMonth(y, m) ?? MonthlyRevenueItem(year: y, month: m);
        byYear[y] = item.total;
        grandByYear[y] = (grandByYear[y] ?? 0.0) + item.total;
      }

      final d24 =
          historical.findMonth(2024, m) ?? MonthlyRevenueItem(year: 2024, month: m);
      final d25 =
          historical.findMonth(2025, m) ?? MonthlyRevenueItem(year: 2025, month: m);
      final d26 =
          historical.findMonth(2026, m) ?? MonthlyRevenueItem(year: 2026, month: m);
      final dFocus = historical.findMonth(focusYear, m) ??
          MonthlyRevenueItem(year: focusYear, month: m);
      final dPrev = historical.findMonth(prevFocusYear, m) ??
          MonthlyRevenueItem(year: prevFocusYear, month: m);

      grand24 += d24.total;
      grand25 += d25.total;
      grand26 += d26.total;
      grandRoom26 += d26.roomRevenue;
      grandNights26 += d26.nights;
      grandOccSum26 += d26.occ;
      grandRoomFocus += dFocus.roomRevenue;
      grandNightsFocus += dFocus.nights;
      grandOccSumFocus += dFocus.occ;

      final g25vs24 =
          d24.total > 0 ? ((d25.total - d24.total) / d24.total) * 100 : null;
      final g26vs25 =
          d25.total > 0 ? ((d26.total - d25.total) / d25.total) * 100 : null;
      final gFocusVsPrev = dPrev.total > 0
          ? ((dFocus.total - dPrev.total) / dPrev.total) * 100
          : null;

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
          byYear: Map<int, double>.unmodifiable(byYear),
          growthFocusVsPrev: gFocusVsPrev,
          nightsFocus: dFocus.nights,
          occFocus: dFocus.occ,
          adrFocus: dFocus.adr,
        ),
      );
    }

    final grandPrevTotal = grandByYear[prevFocusYear] ?? 0.0;
    final grandFocusTotal = grandByYear[focusYear] ?? 0.0;
    final grandGrowth25vs24 =
        grand24 > 0 ? ((grand25 - grand24) / grand24) * 100 : null;
    final grandGrowth26vs25 =
        grand25 > 0 ? ((grand26 - grand25) / grand25) * 100 : null;
    final grandGrowthFocusVsPrev = grandPrevTotal > 0
        ? ((grandFocusTotal - grandPrevTotal) / grandPrevTotal) * 100
        : null;
    final grandAdr26 =
        grandNights26 > 0 ? (grandRoom26 / grandNights26).round() : 0;
    final grandOcc26 = (grandOccSum26 / 12).round();
    final grandAdrFocus =
        grandNightsFocus > 0 ? (grandRoomFocus / grandNightsFocus).round() : 0;
    final grandOccFocus = (grandOccSumFocus / 12).round();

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
      availableYears: List<int>.unmodifiable(years),
      focusYear: focusYear,
      prevFocusYear: prevFocusYear,
      grandByYear: Map<int, double>.unmodifiable(grandByYear),
      grandGrowthFocusVsPrev: grandGrowthFocusVsPrev,
      grandNightsFocus: grandNightsFocus,
      grandOccFocus: grandOccFocus,
      grandAdrFocus: grandAdrFocus,
    );
  }

  /// Aggregates booking counts per room type for the Donut chart (`donutMode == 'room'`).
  static List<DonutSlice> computeDonutByRoomType({
    required List<BookingModel> bookings,
    required List<RoomModel> rooms,
    String roomTypeFilter = 'ALL',
  }) {
    final roomById = <String, RoomModel>{
      for (final r in rooms) r.id: r,
    };
    final normalizedFilter = roomTypeFilter.trim().toLowerCase();
    final counts = <String, int>{};

    for (final b in bookings) {
      final room = roomById[b.roomId];
      final type = room != null
          ? (room.type.trim().isNotEmpty ? room.type.trim() : room.name)
          : (b.roomName?.trim().isNotEmpty == true
              ? b.roomName!.trim()
              : 'Hạng phòng khác');
      if (normalizedFilter != 'all' &&
          normalizedFilter.isNotEmpty &&
          !type.toLowerCase().contains(normalizedFilter)) {
        continue;
      }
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

  /// Aggregates confirmed transaction totals per payment channel from server summary.
  static List<DonutSlice> computeDonutByPaymentMethodFromSummary(
    FinancialSummaryModel summary,
  ) {
    final totals = <String, double>{};
    for (final entry in summary.channels.entries) {
      if (entry.value.totalAmount > 0) {
        totals[entry.key] = entry.value.totalAmount;
      }
    }
    if (totals.isEmpty) {
      if (summary.vietQrTotal > 0) totals['VietQR'] = summary.vietQrTotal;
      if (summary.cashTotal > 0) totals['Tiền mặt'] = summary.cashTotal;
      if (summary.cardTotal > 0) totals['Thẻ tín dụng'] = summary.cardTotal;
      if (summary.otherChannelTotal > 0) {
        totals['Khác'] = summary.otherChannelTotal;
      }
    }
    if (totals.values.every((v) => v <= 0)) return const [];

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
              b.status == BookingStatus.pendingPaymentVerification ||
              b.status == BookingStatus.checkedIn,
        )
        .fold<double>(0.0, (sum, b) => sum + b.paidAmount);
    final pendingDepositConfirmationCount =
        bookings.where((b) => b.isPendingPaymentVerification).length;
    final pendingTransactionCount = transactions
        .where((tx) => tx.status == TransactionStatus.pendingConfirmation)
        .length;

    return RoomStatusKpiSummary(
      totalRooms: totalRooms,
      availableRooms: availableRooms,
      occupiedRooms: occupiedRooms,
      reservedRooms: reservedRooms,
      cleaningRooms: cleaningRooms,
      occRate: occRate,
      totalCollected: totalCollected,
      totalDepositHolding: totalDepositHolding,
      pendingDepositConfirmationCount: pendingDepositConfirmationCount,
      pendingTransactionCount: pendingTransactionCount,
    );
  }

  static ({double? percent, String text}) _computeYoyGrowth({
    required String yearFilter,
    required List<int> years,
    required Map<int, double> filteredByYear,
  }) {
    if (yearFilter == RevenueYearFilter.all) {
      final firstYear = years.first;
      final lastYear = years.last;
      final firstVal = filteredByYear[firstYear] ?? 0.0;
      final lastVal = filteredByYear[lastYear] ?? 0.0;
      if (firstVal > 0 && lastYear > firstYear) {
        final pct = ((lastVal - firstVal) / firstVal) * 100;
        final formatted = pct.toStringAsFixed(1);
        final prefix = double.parse(formatted) >= 0 ? '+' : '';
        return (percent: pct, text: '$prefix$formatted% Lũy Kế');
      }
      return (percent: null, text: 'Tổng Hợp ${years.length} Năm');
    }

    final selectedYear = int.tryParse(yearFilter) ?? years.last;
    if (selectedYear == years.first) {
      return (percent: null, text: 'Năm Cơ Sở');
    }

    final prevYear = selectedYear - 1;
    final currentVal = filteredByYear[selectedYear] ?? 0.0;
    final prevVal = filteredByYear[prevYear] ?? 0.0;
    if (prevVal <= 0) {
      if (selectedYear == years.last) {
        return (percent: null, text: 'Dữ liệu thực tế $selectedYear');
      }
      return (percent: null, text: 'Chưa có dữ liệu năm trước');
    }
    final pct = ((currentVal - prevVal) / prevVal) * 100;
    final formatted = pct.toStringAsFixed(1);
    final prefix = double.parse(formatted) >= 0 ? '+' : '';
    final suffix = selectedYear == years.last ? 'YoY' : 'vs $prevYear';
    return (percent: pct, text: '$prefix$formatted% $suffix');
  }
}
