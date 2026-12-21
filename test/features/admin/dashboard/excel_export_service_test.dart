import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/excel_export_service.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  group('ExcelExportService', () {
    final rooms = [
      const RoomModel(
        id: '201',
        name: 'Deluxe Ocean View',
        type: 'Superior',
        price: 2500000,
      ),
    ];

    final bookings = [
      const BookingModel(
        id: 'BK-901',
        customerName: 'Trần Minh Quân',
        phone: '0909123456',
        cccd: '079099001122',
        roomId: '201',
        roomName: 'Deluxe Ocean View',
        checkIn: '2026-03-10',
        checkOut: '2026-03-12',
        nights: 2,
        minibar: 500000,
        totalAmount: 5500000,
        depositAmount: 2750000,
        paidAmount: 2750000,
        status: BookingStatus.checkedIn,
      ),
    ];

    final transactions = [
      const TransactionModel(
        id: 'TX-901',
        bookingId: 'BK-901',
        customerName: 'Trần Minh Quân',
        type: 'Đặt cọc 50%',
        method: PaymentMethod.vietQr,
        amount: 2750000,
        date: '10/03/2026 14:20',
        year: 2026,
        month: 3,
        status: TransactionStatus.completed,
      ),
      const TransactionModel(
        id: 'TX-902',
        bookingId: 'BK-901',
        customerName: 'Trần Minh Quân',
        type: 'Tiền phòng 2025',
        method: PaymentMethod.cash,
        amount: 2000000,
        date: '10/03/2025 11:00',
        year: 2025,
        month: 3,
        status: TransactionStatus.completed,
      ),
    ];

    test('builds valid 2-sheet .xlsx workbook matching expected sheets and totals', () {
      final historical = RevenueCalculator.buildDynamicHistoricalRevenue(
        transactions: transactions,
        bookings: bookings,
        rooms: rooms,
      );

      const service = ExcelExportService();
      final bytes = service.buildWorkbookBytes(
        historicalRevenue: historical,
        bookings: bookings,
        transactions: transactions,
        exportedAt: DateTime(2026, 3, 15, 10, 30, 0),
      );

      expect(bytes, isNotEmpty);
      final decoded = Excel.decodeBytes(bytes);

      expect(decoded.tables.keys, containsAll([
        ExcelExportService.summarySheetName,
        ExcelExportService.detailSheetName,
      ]));
      expect(decoded.tables.keys.length, 2);

      final summarySheet = decoded.tables[ExcelExportService.summarySheetName]!;
      expect(
        summarySheet.rows.first.first?.value.toString(),
        contains('THE GRAND HORIZON LUXURY RESORT & HOTEL'),
      );
      // Row 4 is column headers, Rows 5..16 are months 01..12, Row 17 is TỔNG CỘNG CẢ NĂM
      expect(summarySheet.rows.length, 18);
      expect(summarySheet.rows[7][0]?.value.toString(), contains('Tháng 03'));
      expect((summarySheet.rows[7][2]?.value as IntCellValue).value, 2000000);
      expect((summarySheet.rows[7][3]?.value as IntCellValue).value, 2750000);
      expect(
        summarySheet.rows[17][0]?.value.toString(),
        contains('TỔNG CỘNG CẢ NĂM'),
      );
      expect((summarySheet.rows[17][3]?.value as IntCellValue).value, 2750000);

      final detailSheet = decoded.tables[ExcelExportService.detailSheetName]!;
      expect(detailSheet.rows.length, 3); // 1 header + 2 transactions
      expect(detailSheet.rows[1][0]?.value.toString(), contains('TX-901'));
      expect(detailSheet.rows[1][1]?.value.toString(), contains('BK-901'));
      expect(detailSheet.rows[1][5]?.value.toString(), contains('079099001122'));
      expect(detailSheet.rows[1][7]?.value.toString(), contains('Deluxe Ocean View'));
      expect((detailSheet.rows[1][9]?.value as IntCellValue).value, 5000000); // 5.5M - 0.5M minibar
      expect((detailSheet.rows[1][10]?.value as IntCellValue).value, 500000);
    });

    test('exportAndShare writes .xlsx file to temp directory and invokes Share Sheet', () async {
      final tempDir = await Directory.systemTemp.createTemp('hotel_excel_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      ShareParams? capturedShareParams;
      final service = ExcelExportService(
        tempDirectoryProvider: () async => tempDir,
        shareHandler: (params) async {
          capturedShareParams = params;
          return const ShareResult('shared', ShareResultStatus.success);
        },
      );

      final historical = RevenueCalculator.buildDynamicHistoricalRevenue(
        transactions: transactions,
        bookings: bookings,
        rooms: rooms,
      );

      final filePath = await service.exportAndShare(
        historicalRevenue: historical,
        bookings: bookings,
        transactions: transactions,
      );

      final file = File(filePath);
      expect(await file.exists(), isTrue);
      expect(filePath, endsWith('Grand_Hotel_Bao_Cao_Doanh_Thu_3_Nam_2024_2026.xlsx'));
      expect(capturedShareParams, isNotNull);
      expect(capturedShareParams!.files?.length, 1);
      expect(capturedShareParams!.files!.first.path, filePath);

      final detailedPath = await service.exportAndShare(
        historicalRevenue: historical,
        bookings: bookings,
        transactions: transactions,
        mode: 'detailed',
      );
      expect(
        detailedPath,
        endsWith('Grand_Hotel_Chi_Tiet_Giao_Dich_3_Nam_2024_2026.xlsx'),
      );

      final multiYearPath = await service.exportAndShare(
        historicalRevenue: historical,
        bookings: bookings,
        transactions: transactions,
        availableYears: const [2024, 2025, 2026, 2027],
      );
      expect(
        multiYearPath,
        endsWith('Grand_Hotel_Bao_Cao_Doanh_Thu_4_Nam_2024_2027.xlsx'),
      );
    });
  });
}
