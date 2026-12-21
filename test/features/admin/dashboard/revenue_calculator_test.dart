import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/financial_summary_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

void main() {
  final sampleRooms = [
    const RoomModel(
      id: '101',
      name: 'Deluxe Ocean View',
      type: 'Superior',
      price: 2000000,
      status: RoomStatus.available,
    ),
    const RoomModel(
      id: '102',
      name: 'Premier Family Suite',
      type: 'Suite',
      price: 3500000,
      status: RoomStatus.occupied,
    ),
    const RoomModel(
      id: '103',
      name: 'Standard Garden',
      type: 'Standard',
      price: 1500000,
      status: RoomStatus.reserved,
    ),
    const RoomModel(
      id: '104',
      name: 'Royal Ocean Villa',
      type: 'Villa',
      price: 6000000,
      status: RoomStatus.cleaning,
    ),
  ];

  group('RevenueCalculator.buildDynamicHistoricalRevenue', () {
    test('returns empty data when there are no confirmed transactions', () {
      final result = RevenueCalculator.buildDynamicHistoricalRevenue(
        transactions: const [
          TransactionModel(
            id: 'TX-P1',
            customerName: 'Nguyễn A',
            type: 'Đặt cọc 50%',
            method: PaymentMethod.vietQr,
            amount: 1000000,
            year: 2026,
            month: 3,
            status: TransactionStatus.pendingConfirmation,
          ),
          TransactionModel(
            id: 'TX-C1',
            customerName: 'Trần B',
            type: 'Tiền phòng',
            method: PaymentMethod.cash,
            amount: 2000000,
            year: 2026,
            month: 3,
            status: TransactionStatus.cancelled,
          ),
        ],
        bookings: const [],
        rooms: sampleRooms,
      );

      expect(result.monthly, isEmpty);
      expect(result.confirmedTransactions, isEmpty);
    });

    test(
      'aggregates 2024-2026 monthly buckets, classifies room/service/deposit, and computes occ & adr',
      () {
        final transactions = [
          // 2024 month 1 (explicit year/month)
          const TransactionModel(
            id: 'TX-1',
            customerName: 'Guest 1',
            type: 'Thanh toán tiền phòng',
            method: PaymentMethod.cash,
            amount: 4000000,
            year: 2024,
            month: 1,
            status: TransactionStatus.completed,
          ),
          // 2025 month 1 (parsed from DD/MM/YYYY HH:mm)
          const TransactionModel(
            id: 'TX-2',
            customerName: 'Guest 2',
            type: 'Đặt cọc 50% phòng 101',
            method: PaymentMethod.vietQr,
            amount: 2500000,
            date: '15/01/2025 14:30',
            status: TransactionStatus.completed,
          ),
          const TransactionModel(
            id: 'TX-3',
            customerName: 'Guest 2',
            type: 'Dịch vụ Minibar & Spa',
            method: PaymentMethod.creditCard,
            amount: 1500000,
            date: '16/01/2025 10:00',
            status: TransactionStatus.success,
          ),
          // 2026 month 1 (parsed from createdAtInstant)
          TransactionModel(
            id: 'TX-4',
            customerName: 'Guest 3',
            type: 'Thu cọc trực tiếp phòng 102',
            method: PaymentMethod.vietQr,
            amount: 6000000,
            status: TransactionStatus.completed,
            createdAtInstant: DateTime(2026, 1, 10, 9, 0),
          ),
          const TransactionModel(
            id: 'TX-5',
            customerName: 'Guest 4',
            type: 'Ẩm thực nhà hàng',
            method: PaymentMethod.cash,
            amount: 1200000,
            year: 2026,
            month: 1,
            status: TransactionStatus.completed,
          ),
          // Ignored pending transaction
          const TransactionModel(
            id: 'TX-IGN',
            customerName: 'Guest Ignored',
            type: 'Đặt cọc VietQR',
            method: PaymentMethod.vietQr,
            amount: 9999999,
            year: 2026,
            month: 1,
            status: TransactionStatus.pendingConfirmation,
          ),
        ];

        final bookings = [
          // ISO checkIn date matching 2026-1
          const BookingModel(
            id: 'BK-1',
            customerName: 'Guest 3',
            roomId: '102',
            checkIn: '2026-01-10',
            checkOut: '2026-01-13',
            nights: 3,
            totalAmount: 7200000,
            paidAmount: 6000000,
            status: BookingStatus.checkedIn,
          ),
          // DD/MM/YYYY checkIn date matching 2025-1
          const BookingModel(
            id: 'BK-2',
            customerName: 'Guest 2',
            roomId: '101',
            checkIn: '15/01/2025',
            checkOut: '17/01/2025',
            nights: 2,
            totalAmount: 4000000,
            paidAmount: 2500000,
            status: BookingStatus.completed,
          ),
          // Booking in a month with NO confirmed transactions (should not create empty month entry)
          const BookingModel(
            id: 'BK-3',
            customerName: 'Guest NoTx',
            roomId: '103',
            checkIn: '2026-07-05',
            checkOut: '2026-07-06',
            nights: 1,
            status: BookingStatus.pendingCheckIn,
          ),
        ];

        final historical = RevenueCalculator.buildDynamicHistoricalRevenue(
          transactions: transactions,
          bookings: bookings,
          rooms: sampleRooms,
        );

        // 3 distinct years (2024, 2025, 2026) x 12 months = 36 records
        expect(historical.monthly.length, 36);
        expect(historical.confirmedTransactions.length, 5);

        final jan24 = historical.findMonth(2024, 1)!;
        expect(jan24.total, 4000000);
        expect(jan24.roomRevenue, 4000000);
        expect(jan24.serviceRevenue, 0);
        expect(jan24.depositCollected, 0);
        expect(jan24.txCount, 1);

        final jan25 = historical.findMonth(2025, 1)!;
        expect(jan25.total, 4000000);
        expect(jan25.roomRevenue, 2500000);
        expect(jan25.serviceRevenue, 1500000);
        expect(jan25.depositCollected, 2500000);
        expect(jan25.bookings, 1);
        expect(jan25.nights, 2);
        // maxNights = 4 * 30 = 120 -> 2/120 = 1.67% -> rounds to 2
        expect(jan25.occ, 2);
        // ADR = round(roomRevenue / nights) = 2500000 / 2 = 1250000
        expect(jan25.adr, 1250000);

        final jan26 = historical.findMonth(2026, 1)!;
        expect(jan26.total, 7200000);
        expect(jan26.roomRevenue, 6000000);
        expect(jan26.serviceRevenue, 1200000);
        expect(jan26.depositCollected, 6000000);
        expect(jan26.bookings, 1);
        expect(jan26.nights, 3);
        // 3 / (4 * 31 = 124) = 2.42% -> rounds to 2
        expect(jan26.occ, 2);
        expect(jan26.adr, 2000000);

        // Month with no transactions remains 0
        final jul26 = historical.findMonth(2026, 7)!;
        expect(jul26.total, 0);
        expect(jul26.nights, 0);
      },
    );

    test('caps monthly occupancy rate at 100%', () {
      final historical = RevenueCalculator.buildDynamicHistoricalRevenue(
        transactions: const [
          TransactionModel(
            id: 'TX-CAP',
            customerName: 'VIP',
            type: 'Tiền phòng',
            method: PaymentMethod.cash,
            amount: 50000000,
            year: 2026,
            month: 2,
          ),
        ],
        bookings: const [
          BookingModel(
            id: 'BK-CAP',
            customerName: 'VIP',
            roomId: '101',
            checkIn: '2026-02-01',
            checkOut: '2026-02-28',
            nights: 60,
          ),
        ],
        rooms: [sampleRooms.first], // maxNights = 1 * 30 = 30
      );

      final feb26 = historical.findMonth(2026, 2)!;
      expect(feb26.occ, 100);
    });

    test('prefers explicit TransactionCategory over keyword fallback', () {
      final withCategory = RevenueCalculator.buildDynamicHistoricalRevenue(
        transactions: const [
          TransactionModel(
            id: 'TX-CAT-SVC',
            customerName: 'Guest S',
            type: 'Thu trực tiếp',
            category: TransactionCategory.service,
            method: PaymentMethod.cash,
            amount: 500000,
            year: 2026,
            month: 2,
          ),
          TransactionModel(
            id: 'TX-CAT-ROOM',
            customerName: 'Guest R',
            type: 'Dịch vụ phụ thu phòng',
            category: TransactionCategory.room,
            method: PaymentMethod.vietQr,
            amount: 1200000,
            year: 2026,
            month: 2,
          ),
        ],
        bookings: const [],
        rooms: sampleRooms,
      );
      final feb26Cat = withCategory.findMonth(2026, 2)!;
      expect(feb26Cat.serviceRevenue, 500000);
      expect(feb26Cat.roomRevenue, 1200000);
    });
  });

  group('RevenueCalculator.computeSummary & computeMatrix', () {
    final historical = HistoricalRevenueData(
      confirmedTransactions: const [],
      monthly: [
        // Q1 entries
        const MonthlyRevenueItem(
          year: 2024,
          month: 1,
          roomRevenue: 10000000,
          total: 10000000,
          nights: 5,
          occ: 20,
          adr: 2000000,
        ),
        const MonthlyRevenueItem(
          year: 2025,
          month: 1,
          roomRevenue: 12000000,
          serviceRevenue: 3000000,
          depositCollected: 5000000,
          total: 15000000,
          nights: 6,
          occ: 25,
          adr: 2000000,
        ),
        const MonthlyRevenueItem(
          year: 2026,
          month: 1,
          roomRevenue: 15000000,
          serviceRevenue: 3000000,
          depositCollected: 8000000,
          total: 18000000,
          nights: 9,
          occ: 36,
          adr: 1666667,
        ),
        // Q2 entry
        const MonthlyRevenueItem(
          year: 2026,
          month: 4,
          roomRevenue: 12000000,
          total: 12000000,
          nights: 4,
          occ: 12,
          adr: 3000000,
        ),
      ],
    );

    test('filters by Q1 and computes YoY for 2026, 2025, 2024, and ALL', () {
      final sum26 = RevenueCalculator.computeSummary(
        historical: historical,
        yearFilter: RevenueYearFilter.y2026,
        periodFilter: RevenuePeriodFilter.q1,
      );
      expect(sum26.totalRevenue, 18000000);
      expect(sum26.roomRevenue, 15000000);
      expect(sum26.serviceRevenue, 3000000);
      expect(sum26.depositCollected, 8000000);
      expect(sum26.settledRevenue, 10000000);
      expect(sum26.totalNights, 9);
      // Q1 with 1 room: 9 / (31 + 28 + 31 = 90) = 10%
      expect(sum26.avgOcc, 10);
      // Room-only ADR = round(15000000 / 9) = 1666667
      expect(sum26.adr, 1666667);
      // Exact RevPAR = round(15000000 / 90) = 166667
      expect(sum26.revPar, 166667);
      // (18M - 15M) / 15M = +20.0% YoY
      expect(sum26.yoyGrowthText, '+20.0% YoY');

      final sum25 = RevenueCalculator.computeSummary(
        historical: historical,
        yearFilter: RevenueYearFilter.y2025,
        periodFilter: RevenuePeriodFilter.q1,
      );
      expect(sum25.yoyGrowthText, '+50.0% vs 2024');

      final sum24 = RevenueCalculator.computeSummary(
        historical: historical,
        yearFilter: RevenueYearFilter.y2024,
        periodFilter: RevenuePeriodFilter.q1,
      );
      expect(sum24.yoyGrowthText, 'Năm Cơ Sở');

      final sumAll = RevenueCalculator.computeSummary(
        historical: historical,
        yearFilter: RevenueYearFilter.all,
        periodFilter: RevenuePeriodFilter.q1,
      );
      expect(sumAll.totalRevenue, 43000000);
      expect(sumAll.yoyGrowthText, '+80.0% Lũy Kế');
    });

    test('builds 12-row matrix with period inclusion flags and grand totals', () {
      final matrix = RevenueCalculator.computeMatrix(
        historical: historical,
        periodFilter: RevenuePeriodFilter.q2,
      );

      expect(matrix.rows.length, 12);
      expect(matrix.rows[0].isIncluded, isFalse); // Month 1 not in Q2
      expect(matrix.rows[3].isIncluded, isTrue); // Month 4 in Q2
      expect(matrix.grand2024, 10000000);
      expect(matrix.grand2025, 15000000);
      expect(matrix.grand2026, 30000000);
      expect(matrix.grandNights2026, 13);
      // (36 + 12) / 12 = 4
      expect(matrix.grandOcc2026, 4);
      // Room-only grand ADR = round(27000000 / 13) = 2076923
      expect(matrix.grandAdr2026, 2076923);
      expect(matrix.grandGrowth26vs25, closeTo(100.0, 0.01));
    });
  });

  group('RevenueCalculator Donut & Room Status KPIs', () {
    test('computes donut slices by room type and payment method, and room KPIs', () {
      final bookings = [
        const BookingModel(
          id: 'BK-A',
          customerName: 'Khách A',
          roomId: '101',
          checkIn: '2026-05-01',
          checkOut: '2026-05-03',
          paidAmount: 2000000,
          status: BookingStatus.checkedIn,
        ),
        const BookingModel(
          id: 'BK-B',
          customerName: 'Khách B',
          roomId: '102',
          checkIn: '2026-05-02',
          checkOut: '2026-05-04',
          paidAmount: 1500000,
          status: BookingStatus.pendingCheckIn,
        ),
        const BookingModel(
          id: 'BK-C',
          customerName: 'Khách C',
          roomId: '101',
          checkIn: '2026-05-05',
          checkOut: '2026-05-06',
          paidAmount: 2000000,
          status: BookingStatus.completed,
        ),
      ];

      final txs = [
        const TransactionModel(
          id: 'TX-A',
          customerName: 'Khách A',
          type: 'Tiền phòng',
          method: PaymentMethod.vietQr,
          amount: 2000000,
          status: TransactionStatus.completed,
        ),
        const TransactionModel(
          id: 'TX-B',
          customerName: 'Khách B',
          type: 'Đặt cọc',
          method: PaymentMethod.vietQr,
          amount: 1500000,
          status: TransactionStatus.pendingConfirmation,
        ),
        const TransactionModel(
          id: 'TX-C',
          customerName: 'Khách C',
          type: 'Tiền phòng',
          method: PaymentMethod.cash,
          amount: 1000000,
          status: TransactionStatus.completed,
        ),
      ];

      final roomSlices = RevenueCalculator.computeDonutByRoomType(
        bookings: bookings,
        rooms: sampleRooms,
      );
      expect(roomSlices.length, 2);
      expect(roomSlices[0].label, 'Superior');
      expect(roomSlices[0].value, 2);
      expect(roomSlices[1].label, 'Suite');
      expect(roomSlices[1].value, 1);

      final paymentSlices =
          RevenueCalculator.computeDonutByPaymentMethod(txs);
      expect(paymentSlices.length, 2);
      expect(paymentSlices[0].label, PaymentMethod.vietQr);
      expect(paymentSlices[0].value, 2000000);
      expect(paymentSlices[1].label, PaymentMethod.cash);
      expect(paymentSlices[1].value, 1000000);

      final roomKpis = RevenueCalculator.computeRoomStatusKpis(
        rooms: sampleRooms,
        bookings: bookings,
        transactions: txs,
      );
      expect(roomKpis.totalRooms, 4);
      expect(roomKpis.availableRooms, 1);
      expect(roomKpis.occupiedRooms, 1);
      expect(roomKpis.reservedRooms, 1);
      expect(roomKpis.cleaningRooms, 1);
      expect(roomKpis.occRate, 25);
      expect(roomKpis.totalCollected, 3000000);
      expect(roomKpis.totalDepositHolding, 3500000);
      expect(roomKpis.pendingTransactionCount, 1);

      final filteredRoomSlices = RevenueCalculator.computeDonutByRoomType(
        bookings: bookings,
        rooms: sampleRooms,
        roomTypeFilter: 'Suite',
      );
      expect(filteredRoomSlices.length, 1);
      expect(filteredRoomSlices.first.label, 'Suite');
    });

    test('resolves dynamic years including 2027 and computes payment donut from summary channels', () {
      final years = RevenueCalculator.resolveAvailableYears(
        monthly: const [MonthlyRevenueItem(year: 2026, month: 1)],
        bookings: const [
          BookingModel(
            id: 'BK-2027',
            customerName: 'Future Guest',
            roomId: '101',
            checkIn: '2027-02-10',
            checkOut: '2027-02-12',
            status: BookingStatus.pendingCheckIn,
          ),
          BookingModel(
            id: 'BK-2028-CANCEL',
            customerName: 'Cancelled Guest',
            roomId: '101',
            checkIn: '2028-02-10',
            checkOut: '2028-02-12',
            status: BookingStatus.cancelled,
          ),
        ],
        currentYear: 2026,
      );
      expect(years, [2024, 2025, 2026, 2027]);

      final hist27 = const HistoricalRevenueData(
        confirmedTransactions: [],
        monthly: [
          MonthlyRevenueItem(year: 2026, month: 1, total: 10000000, roomRevenue: 10000000, nights: 5),
          MonthlyRevenueItem(year: 2027, month: 1, total: 15000000, roomRevenue: 15000000, nights: 6),
        ],
      );
      final sum27 = RevenueCalculator.computeSummary(
        historical: hist27,
        yearFilter: '2027',
        availableYears: years,
      );
      expect(sum27.totalRevenue, 15000000);
      expect(sum27.yoyGrowthText, '+50.0% YoY');

      final matrix27 = RevenueCalculator.computeMatrix(
        historical: hist27,
        availableYears: years,
      );
      expect(matrix27.focusYear, 2027);
      expect(matrix27.grandForYear(2027), 15000000);
      expect(matrix27.effectiveGrandGrowthFocusVsPrev, closeTo(50.0, 0.01));

      final summary = FinancialSummaryModel.fromJson({
        'channels': {
          'VietQR': {'method': 'VietQR', 'totalAmount': 4500000, 'approvedCount': 2},
          'Tiền mặt': {'method': 'Tiền mặt', 'totalAmount': 1500000, 'approvedCount': 1},
        },
      });
      final slices = RevenueCalculator.computeDonutByPaymentMethodFromSummary(summary);
      expect(slices, hasLength(2));
      expect(slices[0].label, 'VietQR');
      expect(slices[0].value, 4500000);
    });
  });
}
