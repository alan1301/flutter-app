import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/screens/booking_detail_screen.dart';
import 'package:hotel_mobile_app/features/booking/screens/my_bookings_screen.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_card.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSecureStorage extends SecureStorageService {
  _FakeSecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async =>
      this.token = token.trim().isEmpty ? null : token.trim();

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> clearAll() async => token = null;
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions options,
    Map<String, dynamic>? body,
  ) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, dynamic>? body;
    if (options.data is Map<String, dynamic>) {
      body = options.data as Map<String, dynamic>;
    } else if (options.data is Map) {
      body = Map<String, dynamic>.from(options.data as Map);
    }
    return handler(options, body);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

const String _sampleBase64Image =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

Map<String, dynamic> _sampleCustomerUser() => {
      'id': 'U-100',
      'username': 'an.nguyen@email.com',
      'fullName': 'NGUYỄN VĂN AN',
      'name': 'NGUYỄN VĂN AN',
      'email': 'an.nguyen@email.com',
      'phone': '0901234567',
      'dob': '1994-05-12',
      'cccd': '079094001234',
      'cccdDate': '2022-03-10',
      'cccdPlace': 'Cục CS QLHC',
      'roleId': 'ROLE_USER',
      'roles': ['ROLE_USER'],
    };

List<Map<String, dynamic>> _sampleRooms() => [
      {
        'id': '101',
        'name': 'Standard Deluxe Ocean',
        'type': 'Standard',
        'price': 2500000,
        'status': RoomStatus.reserved,
      },
    ];

List<Map<String, dynamic>> _sampleBookings({bool bk1Cancelled = false}) => [
      {
        'id': 'BK-QR01',
        'userId': 'U-100',
        'username': 'an.nguyen@email.com',
        'customerName': 'NGUYỄN VĂN AN',
        'phone': '0901234567',
        'cccd': '079094001234',
        'cccdDate': '2022-03-10',
        'cccdPlace': 'Cục CS QLHC',
        'dob': '1994-05-12',
        'cccdFront': _sampleBase64Image,
        'cccdBack': _sampleBase64Image,
        'roomId': '101',
        'roomName': 'Standard Deluxe Ocean',
        'checkIn': '2026-12-05',
        'checkOut': '2026-12-07',
        'nights': 2,
        'addons': [AddonPrices.breakfastMichelin, AddonPrices.airportPickup],
        'minibar': 0,
        'totalAmount': 5850000,
        'depositAmount': 2925000,
        'depositMethod': PaymentMethod.vietQr,
        'paidAmount': 0,
        'remainingAmount': 5850000,
        'status': bk1Cancelled
            ? BookingStatus.cancelled
            : BookingStatus.pendingCheckIn,
        'createdAt': '01/12/2026 14:00',
      },
      {
        'id': 'BK-CASH02',
        'userId': null,
        'username': 'AN.NGUYEN@EMAIL.COM',
        'customerName': 'NGUYỄN VĂN AN',
        'phone': '0901234567',
        'cccd': '079094001234',
        'roomId': '202',
        'roomName': 'Superior Garden View',
        'checkIn': '2026-12-10',
        'checkOut': '2026-12-11',
        'nights': 1,
        'addons': [],
        'totalAmount': 3200000,
        'depositAmount': 0,
        'depositMethod': PaymentMethod.cash,
        'paidAmount': 0,
        'remainingAmount': 3200000,
        'status': BookingStatus.pendingCheckIn,
      },
      {
        'id': 'BK-IN03',
        'userId': 'OTHER',
        'username': 'other',
        'cccd': '079094001234',
        'customerName': 'NGUYỄN VĂN AN',
        'roomId': '301',
        'roomName': 'Executive Royal Suite',
        'checkIn': '2026-11-28',
        'checkOut': '2026-11-30',
        'nights': 2,
        'addons': [AddonPrices.lotusSpa],
        'totalAmount': 11600000,
        'depositAmount': 5800000,
        'depositMethod': PaymentMethod.vietQr,
        'paidAmount': 5800000,
        'remainingAmount': 5800000,
        'status': BookingStatus.checkedIn,
      },
      {
        'id': 'BK-DONE04',
        'userId': 'U-100',
        'customerName': 'NGUYỄN VĂN AN',
        'roomId': '501',
        'roomName': 'Presidential Ocean Villa',
        'checkIn': '2026-10-10',
        'checkOut': '2026-10-11',
        'nights': 1,
        'totalAmount': 12500000,
        'depositAmount': 6250000,
        'depositMethod': PaymentMethod.vietQr,
        'paidAmount': 12500000,
        'remainingAmount': 0,
        'status': BookingStatus.completed,
      },
      {
        'id': 'BK-FOREIGN',
        'userId': 'U-999',
        'username': 'stranger@email.com',
        'cccd': '999999999999',
        'customerName': 'KHÁCH KHÁC',
        'roomId': '999',
        'roomName': 'Hidden Room',
        'checkIn': '2026-12-20',
        'checkOut': '2026-12-21',
        'status': BookingStatus.pendingCheckIn,
      },
    ];

ProviderScope _buildTestApp({
  required _FakeSecureStorage storage,
  required Future<ResponseBody> Function(
    RequestOptions options,
    Map<String, dynamic>? body,
  ) onRequest,
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      secureStorageServiceProvider.overrideWithValue(storage),
      prefsServiceProvider.overrideWithValue(PrefsService()),
      dioClientProvider.overrideWith((ref) {
        return DioClient(
          secureStorage: storage,
          onUnauthorized: () =>
              ref.read(authProvider.notifier).handleSessionExpired(),
          httpClientAdapter: _StubAdapter(onRequest),
        );
      }),
    ],
    child: const GrandHotelApp(),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MyBookingsScreen & BookingDetailScreen', () {
    testWidgets('shows Guest empty state and navigates to Login on CTA tap', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage();
      await tester.pumpWidget(
        _buildTestApp(
          storage: storage,
          onRequest: (options, body) async => _json({'success': true, 'data': []}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đơn của tôi'));
      await tester.pumpAndSettle();

      expect(find.text('Đăng Nhập Để Xem Đơn'), findsOneWidget);
      expect(find.text('Đăng Nhập Ngay'), findsOneWidget);

      await tester.tap(find.byKey(const Key('my_bookings_guest_login_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Đăng Nhập Hệ Thống'), findsOneWidget);
    });

    testWidgets(
      'shows Shimmer while loading, renders cards with deposit warning, filters chips, and supports pull-to-refresh',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage(token: 'cust-jwt');
        final bookingsCompleter = Completer<ResponseBody>();
        var bookingsFetchCount = 0;

        await tester.pumpWidget(
          _buildTestApp(
            storage: storage,
            onRequest: (options, body) async {
              if (options.path == ApiConstants.authMe) {
                return _json({'success': true, 'data': _sampleCustomerUser()});
              }
              if (options.path == ApiConstants.publicRooms) {
                return _json({'success': true, 'data': _sampleRooms()});
              }
              if (options.path == ApiConstants.publicBookings &&
                  options.method == 'GET') {
                bookingsFetchCount++;
                if (bookingsFetchCount == 1) {
                  return bookingsCompleter.future;
                }
                return _json({'success': true, 'data': _sampleBookings()});
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Đơn của tôi'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(BookingShimmerCard), findsAtLeastNWidgets(2));

        bookingsCompleter.complete(
          _json({'success': true, 'data': _sampleBookings()}),
        );
        await tester.pumpAndSettle();

        expect(bookingsFetchCount, 1);
        expect(find.text('Lịch Sử Đặt Phòng'), findsOneWidget);
        expect(find.text('4 đơn'), findsOneWidget);

        // Excludes BK-FOREIGN
        expect(find.byKey(const Key('booking_card_BK-FOREIGN')), findsNothing);
        expect(find.byKey(const Key('booking_card_BK-QR01')), findsOneWidget);

        // Shows pending deposit warning on BK-QR01 (depositAmount > paidAmount && Chờ check-in)
        expect(
          find.byKey(const Key('booking_deposit_warning_BK-QR01')),
          findsOneWidget,
        );
        expect(
          find.text('Chờ lễ tân duyệt cọc: 2.925.000 ₫'),
          findsOneWidget,
        );
        // Does NOT show deposit warning on 0-deposit BK-CASH02
        expect(
          find.byKey(const Key('booking_deposit_warning_BK-CASH02')),
          findsNothing,
        );

        // Filter chips: Đã check-in
        await tester.ensureVisible(
          find.byKey(const Key('my_bookings_chip_checked_in')),
        );
        await tester.tap(find.byKey(const Key('my_bookings_chip_checked_in')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('booking_card_BK-IN03')), findsOneWidget);
        expect(find.byKey(const Key('booking_card_BK-QR01')), findsNothing);

        // Filter chips: Đã hoàn thành
        await tester.ensureVisible(
          find.byKey(const Key('my_bookings_chip_completed')),
        );
        await tester.tap(find.byKey(const Key('my_bookings_chip_completed')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('booking_card_BK-DONE04')), findsOneWidget);
        expect(find.byKey(const Key('booking_card_BK-IN03')), findsNothing);

        // Filter chips: Đã hủy (initially empty -> shows empty filter card + reset button)
        await tester.ensureVisible(
          find.byKey(const Key('my_bookings_chip_cancelled')),
        );
        await tester.tap(find.byKey(const Key('my_bookings_chip_cancelled')));
        await tester.pumpAndSettle();
        expect(find.text('Không có đơn ở trạng thái này'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('my_bookings_reset_filter_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('4 đơn'), findsOneWidget);

        // Pull-to-refresh triggers second GET /public/bookings
        final myBookingsList = find.descendant(
          of: find.byType(MyBookingsScreen),
          matching: find.byType(CustomScrollView),
        );
        await tester.drag(myBookingsList, const Offset(0, 300));
        await tester.pumpAndSettle();
        await tester.fling(myBookingsList, const Offset(0, 420), 1000);
        await tester.pumpAndSettle();
        expect(bookingsFetchCount, 2);
      },
    );

    testWidgets(
      'BookingDetailScreen shows full info, re-opens VietQR sheet with copy buttons, and cancels Chờ check-in booking via dialog',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage(token: 'cust-jwt');
        var bk1Cancelled = false;
        var cancelCalled = false;
        String? capturedCancelStatus;
        var roomsFetchCount = 0;

        final clipboardHistory = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            clipboardHistory.add(args['text']?.toString() ?? '');
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          _buildTestApp(
            storage: storage,
            onRequest: (options, body) async {
              if (options.path == ApiConstants.authMe) {
                return _json({'success': true, 'data': _sampleCustomerUser()});
              }
              if (options.path == ApiConstants.publicRooms) {
                roomsFetchCount++;
                return _json({'success': true, 'data': _sampleRooms()});
              }
              if (options.path == ApiConstants.publicBookings &&
                  options.method == 'GET') {
                return _json({
                  'success': true,
                  'data': _sampleBookings(bk1Cancelled: bk1Cancelled),
                });
              }
              if (options.path == ApiConstants.publicBookingStatus('BK-QR01') &&
                  options.method == 'PUT') {
                cancelCalled = true;
                capturedCancelStatus =
                    options.queryParameters['status']?.toString();
                bk1Cancelled = true;
                final updated = _sampleBookings(bk1Cancelled: true).first;
                return _json({
                  'success': true,
                  'message': 'Cập nhật trạng thái thành công',
                  'data': updated,
                });
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Đơn của tôi'));
        await tester.pumpAndSettle();

        // Tap BK-QR01 card to open BookingDetailScreen
        await tester.tap(find.byKey(const Key('booking_card_BK-QR01')));
        await tester.pumpAndSettle();

        expect(find.text('CHI TIẾT ĐƠN ĐẶT PHÒNG'), findsOneWidget);
        expect(find.text('BK-QR01'), findsOneWidget);
        expect(find.text('NGUYỄN VĂN AN'), findsOneWidget);
        expect(find.text('079094001234'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Buffet Sáng Michelin (2 đêm)'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Phòng 101 - Standard Deluxe Ocean'),
          findsOneWidget,
        );
        expect(find.text('Buffet Sáng Michelin (2 đêm)'), findsOneWidget);
        expect(find.text('400.000 ₫'), findsOneWidget);
        expect(find.text('Đưa Đón Sân Bay'), findsOneWidget);
        expect(find.text('450.000 ₫'), findsOneWidget);

        // Scroll to action buttons for Chờ check-in + VietQR
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_detail_cancel_btn')),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_detail_view_vietqr_btn')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('booking_detail_view_vietqr_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('booking_detail_cancel_btn')),
          findsOneWidget,
        );

        // Open VietQR bottom sheet & verify QR image, bank details, and copy buttons
        await tester.tap(
          find.byKey(const Key('booking_detail_view_vietqr_btn')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('booking_detail_vietqr_sheet')),
          findsOneWidget,
        );
        expect(find.text(BankConfig.accountNo), findsOneWidget);
        expect(find.text('DAT COC BKQR01'), findsOneWidget);

        final qrImage = tester.widget<CachedNetworkImage>(
          find.byKey(const Key('booking_detail_vietqr_image')),
        );
        expect(
          qrImage.imageUrl,
          contains('amount=2925000&addInfo=DAT%20COC%20BKQR01'),
        );

        await tester.ensureVisible(
          find.byKey(const Key('detail_vietqr_copy_account_btn')),
        );
        await tester.tap(
          find.byKey(const Key('detail_vietqr_copy_account_btn')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('detail_vietqr_copy_content_btn')),
        );
        await tester.pump();

        expect(clipboardHistory, [BankConfig.accountNo, 'DAT COC BKQR01']);

        await tester.ensureVisible(
          find.byKey(const Key('detail_vietqr_close_btn')),
        );
        await tester.tap(find.byKey(const Key('detail_vietqr_close_btn')));
        await tester.pumpAndSettle();

        // Wait for floating copy SnackBar to dismiss before tapping Cancel button
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Tap Cancel -> dismiss first, then confirm
        await tester.ensureVisible(
          find.byKey(const Key('booking_detail_cancel_btn')),
        );
        await tester.tap(find.byKey(const Key('booking_detail_cancel_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('cancel_booking_confirm_dialog')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('cancel_dialog_dismiss_btn')));
        await tester.pumpAndSettle();
        expect(cancelCalled, isFalse);

        await tester.tap(find.byKey(const Key('booking_detail_cancel_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cancel_dialog_confirm_btn')));
        await tester.pumpAndSettle();

        expect(cancelCalled, isTrue);
        expect(capturedCancelStatus, BookingStatus.cancelled);
        expect(roomsFetchCount, greaterThanOrEqualTo(2));

        // Both action buttons disappear immediately
        expect(
          find.byKey(const Key('booking_detail_view_vietqr_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('booking_detail_cancel_btn')),
          findsNothing,
        );

        // Scroll back to Hero Summary Card -> status updates to Đã hủy
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_detail_id_text')),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(BookingStatus.cancelled), findsOneWidget);
      },
    );

    testWidgets(
      'hides VietQR button for 0% deposit and hides all action buttons for Đã check-in bookings',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage(token: 'cust-jwt');

        await tester.pumpWidget(
          _buildTestApp(
            storage: storage,
            onRequest: (options, body) async {
              if (options.path == ApiConstants.authMe) {
                return _json({'success': true, 'data': _sampleCustomerUser()});
              }
              if (options.path == ApiConstants.publicRooms) {
                return _json({'success': true, 'data': _sampleRooms()});
              }
              if (options.path == ApiConstants.publicBookings &&
                  options.method == 'GET') {
                return _json({'success': true, 'data': _sampleBookings()});
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Đơn của tôi'));
        await tester.pumpAndSettle();

        // 1. Open BK-CASH02 (Chờ check-in, 0 deposit) -> no VietQR button, yes Cancel button
        final myBookingsScrollable = find
            .descendant(
              of: find.byType(MyBookingsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text('BK-CASH02'),
          150,
          scrollable: myBookingsScrollable,
        );
        await tester.ensureVisible(find.text('BK-CASH02'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('BK-CASH02'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_detail_cancel_btn')),
          250,
          scrollable: find
              .descendant(
                of: find.byType(BookingDetailScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(
          find.byKey(const Key('booking_detail_view_vietqr_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('booking_detail_cancel_btn')),
          findsOneWidget,
        );

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // 2. Open BK-IN03 (Đã check-in) -> neither VietQR nor Cancel button
        await tester.scrollUntilVisible(
          find.text('BK-IN03'),
          150,
          scrollable: myBookingsScrollable,
        );
        await tester.ensureVisible(find.text('BK-IN03'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('BK-IN03'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('booking_detail_view_vietqr_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('booking_detail_cancel_btn')),
          findsNothing,
        );
      },
    );
  });
}
