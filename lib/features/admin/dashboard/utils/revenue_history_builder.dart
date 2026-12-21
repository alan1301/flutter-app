import 'dart:math' as math;

import 'package:hotel_mobile_app/features/admin/dashboard/models/revenue_models.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/financial_summary_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Builds multi-year monthly revenue datasets from server summaries or raw records.
abstract final class RevenueHistoryBuilder {
  /// Actual calendar days in `(year, month)`.
  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// Builds [HistoricalRevenueData] from server-aggregated [FinancialSummaryModel].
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

  /// Aggregates historical monthly revenue, occupancy, and ADR from transactions, bookings, and rooms.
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

      final category = t.category?.trim().toUpperCase();
      if (category == TransactionCategory.service) {
        bucket.serviceRevenue += amount;
      } else if (category == TransactionCategory.room) {
        bucket.roomRevenue += amount;
      } else if (tType.contains('dịch vụ') ||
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
