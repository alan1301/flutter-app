import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Builds and exports the 2-sheet `.xlsx` multi-year financial workbook and invokes the native Share Sheet.
class ExcelExportService {
  const ExcelExportService({
    this.tempDirectoryProvider,
    this.shareHandler,
  });

  static const String summarySheetName = 'BaoCao_TongHop_3Nam';
  static const String detailSheetName = 'ChiTiet_GiaoDich';
  static const String _xlsxMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  final Future<Directory> Function()? tempDirectoryProvider;
  final Future<ShareResult> Function(ShareParams params)? shareHandler;

  List<int> _resolveYears(
    HistoricalRevenueData historicalRevenue,
    List<TransactionModel> transactions,
    List<BookingModel> bookings,
    List<int>? explicitYears,
  ) {
    if (explicitYears != null && explicitYears.isNotEmpty) {
      return List<int>.from(explicitYears)..sort();
    }
    return RevenueCalculator.resolveAvailableYears(
      monthly: historicalRevenue.monthly,
      transactions: transactions.isNotEmpty
          ? transactions
          : historicalRevenue.confirmedTransactions,
      bookings: bookings,
    );
  }

  /// Generates raw `.xlsx` workbook bytes containing summary and `ChiTiet_GiaoDich` sheets.
  Uint8List buildWorkbookBytes({
    required HistoricalRevenueData historicalRevenue,
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    List<int>? availableYears,
    DateTime? exportedAt,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final now = exportedAt ?? DateTime.now();
    final exportedLabel = DateFormat('dd/MM/yyyy HH:mm:ss').format(now);
    final years = _resolveYears(
      historicalRevenue,
      transactions,
      bookings,
      availableYears,
    );
    final resolvedSummarySheetName = years.length == 3
        ? summarySheetName
        : 'BaoCao_TongHop_${years.length}Nam';

    final workbook = Excel.createExcel();
    final defaultSheet = workbook.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != resolvedSummarySheetName) {
      workbook.rename(defaultSheet, resolvedSummarySheetName);
    }

    final summarySheet = workbook[resolvedSummarySheetName];
    _populateSummarySheet(
      sheet: summarySheet,
      historicalRevenue: historicalRevenue,
      years: years,
      exportedLabel: exportedLabel,
      isEn: useEn,
    );

    final detailSheet = workbook[detailSheetName];
    _populateTransactionsSheet(
      sheet: detailSheet,
      bookings: bookings,
      transactions: transactions,
      fallbackYear: now.year,
      isEn: useEn,
    );

    final encoded = workbook.encode();
    if (encoded == null) {
      throw StateError(
        useEn
            ? 'Failed to encode Excel (.xlsx) workbook.'
            : 'Không thể mã hóa tệp Excel (.xlsx).',
      );
    }
    return Uint8List.fromList(encoded);
  }

  /// Writes the `.xlsx` file to temporary storage and opens the platform Share Sheet.
  Future<String> exportAndShare({
    required HistoricalRevenueData historicalRevenue,
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    List<int>? availableYears,
    String mode = 'summary',
    DateTime? exportedAt,
    bool? isEn,
  }) async {
    final useEn = isEn ?? AppL10n.isEn;
    final years = _resolveYears(
      historicalRevenue,
      transactions,
      bookings,
      availableYears,
    );
    final firstYear = years.first;
    final lastYear = years.last;
    final yearCount = years.length;
    final rangeSuffix = '${firstYear}_$lastYear';

    final bytes = buildWorkbookBytes(
      historicalRevenue: historicalRevenue,
      bookings: bookings,
      transactions: transactions,
      availableYears: years,
      exportedAt: exportedAt,
      isEn: useEn,
    );

    final fileName = mode == 'detailed'
        ? (useEn
            ? 'Grand_Hotel_Transaction_Details_$rangeSuffix.xlsx'
            : 'Grand_Hotel_Chi_Tiet_Giao_Dich_${yearCount}_Nam_$rangeSuffix.xlsx')
        : (useEn
            ? 'Grand_Hotel_${yearCount}Year_Revenue_Report_$rangeSuffix.xlsx'
            : 'Grand_Hotel_Bao_Cao_Doanh_Thu_${yearCount}_Nam_$rangeSuffix.xlsx');

    final dir =
        await (tempDirectoryProvider?.call() ?? getTemporaryDirectory());
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    final params = ShareParams(
      files: [XFile(file.path, mimeType: _xlsxMimeType)],
      subject: useEn
          ? '$yearCount-Year Revenue Report ($firstYear - $lastYear) - Grand Hotel'
          : 'Báo Cáo Doanh Thu $yearCount Năm ($firstYear - $lastYear) - Grand Hotel',
      text: useEn
          ? 'Grand Hotel $yearCount-year revenue summary and transaction details.'
          : 'Báo cáo tổng hợp doanh thu $yearCount năm & chi tiết giao dịch Grand Hotel.',
    );

    if (shareHandler != null) {
      await shareHandler!(params);
    } else {
      await SharePlus.instance.share(params);
    }

    return file.path;
  }

  void _populateSummarySheet({
    required Sheet sheet,
    required HistoricalRevenueData historicalRevenue,
    required List<int> years,
    required String exportedLabel,
    required bool isEn,
  }) {
    final firstYear = years.first;
    final lastYear = years.last;
    final yearCount = years.length;

    sheet.appendRow([
      TextCellValue('THE GRAND HORIZON LUXURY RESORT & HOTEL'),
    ]);
    sheet.appendRow([
      TextCellValue(
        isEn
            ? '$yearCount-YEAR REVENUE & BUSINESS PERFORMANCE REPORT ($firstYear - $lastYear)'
            : 'BÁO CÁO KẾT QUẢ KINH DOANH & TỔNG HỢP DOANH THU $yearCount NĂM ($firstYear - $lastYear)',
      ),
    ]);
    sheet.appendRow([
      TextCellValue(
        isEn
            ? 'Exported: $exportedLabel | Currency: VND | Finance Department'
            : 'Thời gian xuất: $exportedLabel | Đơn vị tính: VNĐ | Kiểm toán: Ban Tài Chính Khách Sạn',
      ),
    ]);
    sheet.appendRow([TextCellValue('')]);
    sheet.appendRow([
      TextCellValue(isEn ? 'Month / Period' : 'Tháng / Kỳ Báo Cáo'),
      for (final y in years)
        TextCellValue(isEn ? '$y Revenue (VND)' : 'Doanh Thu $y (VNĐ)'),
      for (var i = 1; i < years.length; i++)
        TextCellValue(
          isEn
              ? 'Growth ${years[i]} vs ${years[i - 1]}'
              : 'Tăng Trưởng ${years[i]} vs ${years[i - 1]}',
        ),
      TextCellValue(isEn ? 'Room Nights ($lastYear)' : 'Đêm Phòng ($lastYear)'),
      TextCellValue(
        isEn ? 'Occupancy ($lastYear)' : 'Tỷ Lệ Lấp Đầy ($lastYear)',
      ),
      TextCellValue(
        isEn ? 'ADR ($lastYear) (VND)' : 'Giá TB ADR ($lastYear) (VNĐ)',
      ),
    ]);

    final totalsByYear = <int, double>{
      for (final y in years) y: 0.0,
    };
    int totNightsFocus = 0;
    int totOccFocus = 0;

    for (var m = 1; m <= 12; m++) {
      final monthData = <int, MonthlyRevenueItem>{
        for (final y in years)
          y: historicalRevenue.findMonth(y, m) ??
              MonthlyRevenueItem(year: y, month: m),
      };
      for (final y in years) {
        totalsByYear[y] = (totalsByYear[y] ?? 0.0) + monthData[y]!.total;
      }
      final focusItem = monthData[lastYear]!;
      totNightsFocus += focusItem.nights;
      totOccFocus += focusItem.occ;

      final monthLabel = isEn
          ? 'Month ${m.toString().padLeft(2, '0')}'
          : 'Tháng ${m.toString().padLeft(2, '0')}';

      sheet.appendRow([
        TextCellValue(monthLabel),
        for (final y in years) IntCellValue(monthData[y]!.total.round()),
        for (var i = 1; i < years.length; i++)
          TextCellValue(
            _formatGrowthCell(
              monthData[years[i]]!.total,
              monthData[years[i - 1]]!.total,
            ),
          ),
        IntCellValue(focusItem.nights),
        TextCellValue('${focusItem.occ}%'),
        IntCellValue(focusItem.adr),
      ]);
    }

    final focusTotal = totalsByYear[lastYear] ?? 0.0;
    final grandAdr =
        totNightsFocus > 0 ? (focusTotal / totNightsFocus).round() : 0;
    final grandOccFocus = (totOccFocus / 12).round();

    sheet.appendRow([
      TextCellValue(isEn ? 'FULL YEAR TOTAL' : 'TỔNG CỘNG CẢ NĂM'),
      for (final y in years) IntCellValue((totalsByYear[y] ?? 0.0).round()),
      for (var i = 1; i < years.length; i++)
        TextCellValue(
          _formatGrowthCell(
            totalsByYear[years[i]] ?? 0.0,
            totalsByYear[years[i - 1]] ?? 0.0,
          ),
        ),
      IntCellValue(totNightsFocus),
      TextCellValue('$grandOccFocus%'),
      IntCellValue(grandAdr),
    ]);

    final widths = <double>[
      18,
      for (final _ in years) 22,
      for (var i = 1; i < years.length; i++) 22,
      18,
      18,
      22,
    ];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  void _populateTransactionsSheet({
    required Sheet sheet,
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    required int fallbackYear,
    required bool isEn,
  }) {
    sheet.appendRow([
      TextCellValue(isEn ? 'Transaction ID' : 'Mã Giao Dịch'),
      TextCellValue(isEn ? 'Booking ID' : 'Mã Booking'),
      TextCellValue(isEn ? 'Date/Time' : 'Thời Gian'),
      TextCellValue(isEn ? 'Year' : 'Năm'),
      TextCellValue(isEn ? 'Guest Name' : 'Họ Tên Khách'),
      TextCellValue(isEn ? 'ID Number' : 'Số CCCD'),
      TextCellValue(isEn ? 'Phone' : 'Số ĐT'),
      TextCellValue(isEn ? 'Room' : 'Hạng Phòng'),
      TextCellValue(isEn ? 'Nights' : 'Đêm'),
      TextCellValue(isEn ? 'Room Charge' : 'Tiền Phòng'),
      TextCellValue(isEn ? 'Services' : 'Dịch Vụ'),
      TextCellValue(isEn ? 'Deposit' : 'Tiền Cọc'),
      TextCellValue(isEn ? 'Total' : 'Tổng Tiền'),
      TextCellValue(isEn ? 'Method' : 'Phương Thức'),
      TextCellValue(isEn ? 'Status' : 'Trạng Thái'),
    ]);

    final bookingMap = <String, BookingModel>{
      for (final b in bookings) b.id: b,
    };

    for (final t in transactions) {
      final b = t.bookingId != null ? bookingMap[t.bookingId!] : null;
      final rawDate = t.date?.trim().isNotEmpty == true
          ? t.date!.trim()
          : (t.createdAtInstant != null
              ? DateFormat('dd/MM/yyyy HH:mm')
                  .format(t.createdAtInstant!.toLocal())
              : '');
      final yearMatch = RegExp(r'(20\d{2})').firstMatch(rawDate);
      final parsedYear = t.year ??
          (yearMatch != null
              ? int.tryParse(yearMatch.group(1)!) ?? fallbackYear
              : fallbackYear);

      final nights = b?.nights ?? 1;
      final serviceAmount = b?.minibar ?? 0.0;
      final totalAmount = b?.totalAmount ?? t.amount;
      final roomAmount = math.max(0.0, totalAmount - serviceAmount);
      final depositAmount = b?.depositAmount ?? 0.0;
      final customerName = t.customerName.trim().isNotEmpty
          ? t.customerName
          : (b?.customerName ?? '---');
      final status = b?.status ??
          (t.status.trim().isNotEmpty
              ? t.status
              : (t.type.trim().isNotEmpty
                  ? t.type
                  : (isEn ? 'Recorded' : 'Đã ghi nhận')));

      sheet.appendRow([
        TextCellValue(t.id),
        TextCellValue(t.bookingId ?? ''),
        TextCellValue(rawDate.isNotEmpty ? rawDate : '---'),
        IntCellValue(parsedYear),
        TextCellValue(customerName),
        TextCellValue(b?.cccd?.trim().isNotEmpty == true ? b!.cccd! : '---'),
        TextCellValue(b?.phone?.trim().isNotEmpty == true ? b!.phone! : '---'),
        TextCellValue(
          b?.roomName?.trim().isNotEmpty == true ? b!.roomName! : '---',
        ),
        IntCellValue(nights),
        IntCellValue(roomAmount.round()),
        IntCellValue(serviceAmount.round()),
        IntCellValue(depositAmount.round()),
        IntCellValue(totalAmount.round()),
        TextCellValue(
          t.method.trim().isNotEmpty
              ? DomainL10n.paymentMethod(t.method, isEn: isEn)
              : '---',
        ),
        TextCellValue(DomainL10n.status(status, isEn: isEn)),
      ]);
    }

    const widths = <double>[
      16,
      16,
      20,
      10,
      24,
      16,
      14,
      24,
      8,
      16,
      14,
      16,
      16,
      16,
      18,
    ];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  String _formatGrowthCell(double current, double previous) {
    if (previous <= 0) return '—';
    final pct = ((current - previous) / previous) * 100;
    return '${pct.toStringAsFixed(1)}%';
  }
}

/// Provides the singleton [ExcelExportService].
final excelExportServiceProvider = Provider<ExcelExportService>(
  (ref) => const ExcelExportService(),
);
