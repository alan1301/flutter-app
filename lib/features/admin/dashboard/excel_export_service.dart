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

/// Builds and exports the 2-sheet `.xlsx` 3-year financial workbook and invokes the native Share Sheet.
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

  /// Generates raw `.xlsx` workbook bytes containing `BaoCao_TongHop_3Nam` and `ChiTiet_GiaoDich`.
  Uint8List buildWorkbookBytes({
    required HistoricalRevenueData historicalRevenue,
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    DateTime? exportedAt,
    bool? isEn,
  }) {
    final useEn = isEn ?? AppL10n.isEn;
    final now = exportedAt ?? DateTime.now();
    final exportedLabel = DateFormat('dd/MM/yyyy HH:mm:ss').format(now);

    final workbook = Excel.createExcel();
    final defaultSheet = workbook.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != summarySheetName) {
      workbook.rename(defaultSheet, summarySheetName);
    }

    final summarySheet = workbook[summarySheetName];
    _populateSummarySheet(
      sheet: summarySheet,
      historicalRevenue: historicalRevenue,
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
    String mode = 'summary',
    DateTime? exportedAt,
    bool? isEn,
  }) async {
    final useEn = isEn ?? AppL10n.isEn;
    final bytes = buildWorkbookBytes(
      historicalRevenue: historicalRevenue,
      bookings: bookings,
      transactions: transactions,
      exportedAt: exportedAt,
      isEn: useEn,
    );

    final fileName = mode == 'detailed'
        ? (useEn
            ? 'Grand_Hotel_Transaction_Details_2024_2026.xlsx'
            : 'Grand_Hotel_Chi_Tiet_Giao_Dich_3_Nam_2024_2026.xlsx')
        : (useEn
            ? 'Grand_Hotel_3Year_Revenue_Report_2024_2026.xlsx'
            : 'Grand_Hotel_Bao_Cao_Doanh_Thu_3_Nam_2024_2026.xlsx');

    final dir =
        await (tempDirectoryProvider?.call() ?? getTemporaryDirectory());
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    final params = ShareParams(
      files: [XFile(file.path, mimeType: _xlsxMimeType)],
      subject: useEn
          ? '3-Year Revenue Report (2024 - 2026) - Grand Hotel'
          : 'Báo Cáo Doanh Thu 3 Năm (2024 - 2026) - Grand Hotel',
      text: useEn
          ? 'Grand Hotel 3-year revenue summary and transaction details.'
          : 'Báo cáo tổng hợp doanh thu 3 năm & chi tiết giao dịch Grand Hotel.',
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
    required String exportedLabel,
    required bool isEn,
  }) {
    sheet.appendRow([
      TextCellValue('THE GRAND HORIZON LUXURY RESORT & HOTEL'),
    ]);
    sheet.appendRow([
      TextCellValue(
        isEn
            ? '3-YEAR REVENUE & BUSINESS PERFORMANCE REPORT (2024 - 2026)'
            : 'BÁO CÁO KẾT QUẢ KINH DOANH & TỔNG HỢP DOANH THU 3 NĂM (2024 - 2026)',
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
      TextCellValue(isEn ? '2024 Revenue (VND)' : 'Doanh Thu 2024 (VNĐ)'),
      TextCellValue(isEn ? '2025 Revenue (VND)' : 'Doanh Thu 2025 (VNĐ)'),
      TextCellValue(isEn ? '2026 Revenue (VND)' : 'Doanh Thu 2026 (VNĐ)'),
      TextCellValue(
        isEn ? 'Growth 2025 vs 2024' : 'Tăng Trưởng 2025 vs 2024',
      ),
      TextCellValue(
        isEn ? 'Growth 2026 vs 2025' : 'Tăng Trưởng 2026 vs 2025',
      ),
      TextCellValue(isEn ? 'Room Nights (2026)' : 'Đêm Phòng (2026)'),
      TextCellValue(isEn ? 'Occupancy (2026)' : 'Tỷ Lệ Lấp Đầy (2026)'),
      TextCellValue(isEn ? 'ADR (2026) (VND)' : 'Giá TB ADR (2026) (VNĐ)'),
    ]);

    double tot24 = 0;
    double tot25 = 0;
    double tot26 = 0;
    int totNights26 = 0;
    int totOcc26 = 0;

    for (var m = 1; m <= 12; m++) {
      final d24 = historicalRevenue.findMonth(2024, m) ??
          MonthlyRevenueItem(year: 2024, month: m);
      final d25 = historicalRevenue.findMonth(2025, m) ??
          MonthlyRevenueItem(year: 2025, month: m);
      final d26 = historicalRevenue.findMonth(2026, m) ??
          MonthlyRevenueItem(year: 2026, month: m);

      final t24 = d24.total;
      final t25 = d25.total;
      final t26 = d26.total;

      tot24 += t24;
      tot25 += t25;
      tot26 += t26;
      totNights26 += d26.nights;
      totOcc26 += d26.occ;

      final g25vs24 = _formatGrowthCell(t25, t24);
      final g26vs25 = _formatGrowthCell(t26, t25);
      final monthLabel = isEn
          ? 'Month ${m.toString().padLeft(2, '0')}'
          : 'Tháng ${m.toString().padLeft(2, '0')}';

      sheet.appendRow([
        TextCellValue(monthLabel),
        IntCellValue(t24.round()),
        IntCellValue(t25.round()),
        IntCellValue(t26.round()),
        TextCellValue(g25vs24),
        TextCellValue(g26vs25),
        IntCellValue(d26.nights),
        TextCellValue('${d26.occ}%'),
        IntCellValue(d26.adr),
      ]);
    }

    final grandG25vs24 = _formatGrowthCell(tot25, tot24);
    final grandG26vs25 = _formatGrowthCell(tot26, tot25);
    final grandAdr = totNights26 > 0 ? (tot26 / totNights26).round() : 0;
    final grandOcc26 = (totOcc26 / 12).round();

    sheet.appendRow([
      TextCellValue(isEn ? 'FULL YEAR TOTAL' : 'TỔNG CỘNG CẢ NĂM'),
      IntCellValue(tot24.round()),
      IntCellValue(tot25.round()),
      IntCellValue(tot26.round()),
      TextCellValue(grandG25vs24),
      TextCellValue(grandG26vs25),
      IntCellValue(totNights26),
      TextCellValue('$grandOcc26%'),
      IntCellValue(grandAdr),
    ]);

    const widths = <double>[18, 22, 22, 22, 22, 22, 18, 18, 22];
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
