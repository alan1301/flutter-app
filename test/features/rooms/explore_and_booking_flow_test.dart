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
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/rooms/screens/room_detail_screen.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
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

List<Map<String, dynamic>> _sampleRooms() => [
      {
        'id': '101',
        'name': 'Standard Deluxe Ocean',
        'type': 'Standard',
        'price': 2500000,
        'status': RoomStatus.available,
        'image': _sampleBase64Image,
        'beds': '1 Giường King',
        'size': '38 m²',
        'view': 'Hướng biển',
        'maxGuests': 2,
      },
      {
        'id': '202',
        'name': 'Superior Garden View',
        'type': 'Superior',
        'price': 3200000,
        'status': RoomStatus.occupied,
        'image': null,
        'beds': '2 Giường Queen',
        'size': '45 m²',
        'view': 'Hướng vườn',
        'maxGuests': 3,
      },
      {
        'id': '301',
        'name': 'Executive Royal Suite',
        'type': 'Suite',
        'price': 5500000,
        'status': RoomStatus.reserved,
        'image': null,
        'beds': '1 Giường King + Sofa',
        'size': '70 m²',
        'view': 'Toàn cảnh vịnh',
        'maxGuests': 4,
      },
      {
        'id': '501',
        'name': 'Presidential Ocean Villa',
        'type': 'Villa',
        'price': 12500000,
        'status': RoomStatus.cleaning,
        'image': null,
        'beds': '3 Giường King',
        'size': '180 m²',
        'view': 'Hồ bơi riêng',
        'maxGuests': 6,
      },
    ];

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
      'cccdFront': _sampleBase64Image,
      'cccdBack': _sampleBase64Image,
      'roleId': 'ROLE_USER',
      'roles': ['ROLE_USER'],
      'effectivePermissions': {'CREATE_BOOKING': true},
    };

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

  group('ExploreHomeScreen & RoomDetailScreen', () {
    testWidgets(
      'displays rooms, all 4 status badges, category chip filter, search validation, and redirects Guest on book',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage();
        var roomsFetchCount = 0;

        await tester.pumpWidget(
          _buildTestApp(
            storage: storage,
            onRequest: (options, body) async {
              if (options.path == ApiConstants.publicRooms) {
                roomsFetchCount++;
                return _json({'success': true, 'data': _sampleRooms()});
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(roomsFetchCount, 1);
        expect(find.text('GRAND HOTEL & RESORTS'), findsOneWidget);
        expect(find.text('Trải Nghiệm Kỳ Nghỉ 5 Sao'), findsOneWidget);

        // Filter chips present (scroll down past the hero/search card first)
        final mainScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('explore_chip_ALL')),
          200,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('explore_chip_ALL')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('explore_chip_ALL')), findsOneWidget);
        expect(find.byKey(const Key('explore_chip_Standard')), findsOneWidget);
        expect(find.byKey(const Key('explore_chip_Superior')), findsOneWidget);
        expect(find.byKey(const Key('explore_chip_Suite')), findsOneWidget);
        expect(find.byKey(const Key('explore_chip_Villa')), findsOneWidget);

        // Scroll to verify Room 101 card with 'Còn trống' and 'Đặt Ngay'
        await tester.scrollUntilVisible(
          find.byKey(const Key('room_book_btn_101')),
          250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();
        expect(find.text('PHÒNG 101'), findsOneWidget);
        expect(find.text('Còn trống'), findsOneWidget);
        expect(find.text('2.500.000 ₫'), findsOneWidget);
        expect(find.byKey(const Key('room_book_btn_101')), findsOneWidget);

        // Scroll through remaining cards to verify all statuses render properly
        await tester.scrollUntilVisible(
          find.text('PHÒNG 202'),
          250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.text('PHÒNG 202'));
        await tester.pumpAndSettle();
        expect(find.text('Đang thuê'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('PHÒNG 301'),
          250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.text('PHÒNG 301'));
        await tester.pumpAndSettle();
        expect(find.text('Đã đặt'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('PHÒNG 501'),
          250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.text('PHÒNG 501'));
        await tester.pumpAndSettle();
        expect(find.text('Đang dọn'), findsOneWidget);
        expect(find.text('Hết phòng'), findsWidgets);

        // Scroll back up to filter chips & tap Suite -> shows only PHÒNG 301
        await tester.scrollUntilVisible(
          find.byKey(const Key('explore_chip_Suite')),
          -250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('explore_chip_Suite')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('explore_chip_Suite')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('PHÒNG 301'),
          250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.text('PHÒNG 301'));
        await tester.pumpAndSettle();
        expect(find.text('PHÒNG 301'), findsOneWidget);
        expect(find.text('PHÒNG 101'), findsNothing);

        // Tap ALL chip -> restores PHÒNG 101
        await tester.scrollUntilVisible(
          find.byKey(const Key('explore_chip_ALL')),
          -250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('explore_chip_ALL')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('explore_chip_ALL')));
        await tester.pumpAndSettle();

        // Scroll up to search card and validate checkOut > checkIn
        await tester.scrollUntilVisible(
          find.byKey(const Key('explore_checkin_field')),
          -250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('explore_checkin_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('explore_checkin_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        expect(
          find.text('Ngày trả phòng phải sau ngày nhận phòng.'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.byKey(const Key('explore_search_btn')));
        await tester.tap(find.byKey(const Key('explore_search_btn')));
        await tester.pumpAndSettle();
        expect(
          find.text('Ngày trả phòng phải sau ngày nhận phòng.'),
          findsWidgets,
        );

        // Wait for floating error toast to dismiss before tapping room card button
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Guest taps Đặt Ngay -> navigates to /login
        await tester.scrollUntilVisible(
          find.byKey(const Key('room_book_btn_101')),
          250,
          scrollable: mainScrollable,
        );
        await tester.ensureVisible(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();
        expect(find.text('Đăng Nhập Hệ Thống'), findsOneWidget);
      },
    );

    testWidgets(
      'RoomDetailScreen opens from room card, shows SliverAppBar & deposit policy, requires login for Guest',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage();
        await tester.pumpWidget(
          _buildTestApp(
            storage: storage,
            onRequest: (options, body) async {
              if (options.path == ApiConstants.publicRooms) {
                return _json({'success': true, 'data': _sampleRooms()});
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('room_card_101')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byKey(const Key('room_card_101')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('room_card_101')));
        await tester.pumpAndSettle();

        expect(find.byType(RoomDetailScreen), findsOneWidget);
        expect(find.text('Standard Deluxe Ocean'), findsOneWidget);
        expect(find.text('PHÒNG 101'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Chính Sách Đặt Cọc 5 Sao'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Chính Sách Đặt Cọc 5 Sao'), findsOneWidget);
        expect(find.text('Đặt Phòng Ngay'), findsOneWidget);

        await tester.tap(find.byKey(const Key('room_detail_book_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Đăng Nhập Hệ Thống'), findsOneWidget);
      },
    );
  });

  group('BookingFlowScreen & VietQrPaymentScreen', () {
    testWidgets(
      'auto-fills currentUser + CCCD, recalculates add-ons & 0% deposit, calls POST /public/bookings and opens My Bookings',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage(token: 'cust-jwt');
        Map<String, dynamic>? capturedBookingPayload;
        var roomsFetchCount = 0;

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
                return _json({'success': true, 'data': []});
              }
              if (options.path == ApiConstants.publicBookings &&
                  options.method == 'POST') {
                capturedBookingPayload = body;
                return _json({
                  'success': true,
                  'message': 'Đặt phòng thành công',
                  'data': {
                    ...?body,
                    'id': 'BK-DIRECT99',
                  },
                });
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        // Scroll down and tap Đặt Ngay on Room 101
        await tester.scrollUntilVisible(
          find.byKey(const Key('room_book_btn_101')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();

        // Auto-filled user & CCCD fields
        expect(find.text('NGUYỄN VĂN AN'), findsOneWidget);
        expect(find.text('0901234567'), findsOneWidget);
        expect(find.text('079094001234'), findsOneWidget);
        expect(find.text('Đổi ảnh'), findsNWidgets(2));

        // Initial price: breakfast defaults to OFF (BUG-25) -> 2.500.000; 50% deposit = 1.250.000 ₫
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_deposit_amount_text')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_deposit_amount_text')),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('booking_deposit_amount_text')),
              )
              .data,
          '1.250.000 ₫',
        );

        // Toggle Breakfast (+200.000 ₫) + Airport Pickup (+450.000 ₫) -> total 3.150.000, 50% = 1.575.000 ₫
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_addon_breakfast')),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_addon_breakfast')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('booking_addon_breakfast')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('booking_addon_pickup')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('booking_addon_pickup')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_deposit_amount_text')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_deposit_amount_text')),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('booking_deposit_amount_text')),
              )
              .data,
          '1.575.000 ₫',
        );

        // Switch deposit percent to 0%
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_deposit_selector')),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_deposit_selector')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('booking_deposit_selector')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Không Đặt Cọc – Thanh Toán Khi Trả Phòng (0%)').last,
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_deposit_amount_text')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_deposit_amount_text')),
        );
        await tester.pumpAndSettle();
        expect(find.text('0 ₫'), findsOneWidget);
        expect(find.text('Xác Nhận Đặt Phòng'), findsOneWidget);

        // Submit direct booking
        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_submit_btn')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byKey(const Key('booking_submit_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('booking_submit_btn')));
        await tester.pumpAndSettle();

        expect(capturedBookingPayload, isNotNull);
        expect(capturedBookingPayload?['roomId'], '101');
        expect(capturedBookingPayload?['customerName'], 'NGUYỄN VĂN AN');
        expect(capturedBookingPayload?['totalAmount'], 3150000.0);
        expect(capturedBookingPayload?['depositAmount'], 0.0);
        expect(
          capturedBookingPayload?['addons'],
          containsAll([
            AddonPrices.breakfastMichelin,
            AddonPrices.airportPickup,
          ]),
        );
        expect(roomsFetchCount, greaterThanOrEqualTo(2));
        expect(find.text('Lịch Sử Đặt Phòng'), findsOneWidget);
      },
    );

    testWidgets(
      'navigates to VietQrPaymentScreen with 10-min hold, copies MB Bank info, calls confirm-payment, and opens My Bookings',
      (WidgetTester tester) async {
        final storage = _FakeSecureStorage(token: 'cust-jwt');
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

        final callLog = <String>[];
        String? capturedIdempotencyKey;
        Map<String, dynamic>? capturedBooking;
        Map<String, dynamic>? capturedTransaction;

        await tester.pumpWidget(
          _buildTestApp(
            storage: storage,
            onRequest: (options, body) async {
              if (options.path == ApiConstants.authMe) {
                return _json({'success': true, 'data': _sampleCustomerUser()});
              }
              if (options.path == ApiConstants.publicRooms) {
                callLog.add('GET_ROOMS');
                return _json({'success': true, 'data': _sampleRooms()});
              }
              if (options.path == ApiConstants.publicBookings &&
                  options.method == 'GET') {
                return _json({'success': true, 'data': []});
              }
              if (options.path == ApiConstants.publicBookings &&
                  options.method == 'POST') {
                callLog.add('POST_BOOKING');
                capturedIdempotencyKey =
                    options.headers['X-Idempotency-Key']?.toString();
                capturedBooking = body;
                return _json({
                  'success': true,
                  'message': 'Đã giữ chỗ phòng trong 10 phút',
                  'data': {
                    ...?body,
                    'id': 'BK-QR8888',
                    'status': BookingStatus.holding,
                    'sagaId': 'SAGA-8888',
                    'holdExpiresAt': DateTime.now()
                        .toUtc()
                        .add(const Duration(minutes: 10))
                        .toIso8601String(),
                  },
                });
              }
              if (options.path ==
                      ApiConstants.publicBookingConfirmPayment('BK-QR8888') &&
                  options.method == 'POST') {
                callLog.add('CONFIRM_PAYMENT');
                capturedTransaction = body;
                return _json({
                  'success': true,
                  'message': 'Đã xác nhận thanh toán VietQR',
                  'data': {
                    'booking': {
                      ...?capturedBooking,
                      'id': 'BK-QR8888',
                      'status': BookingStatus.pendingCheckIn,
                      'sagaId': 'SAGA-8888',
                    },
                    'transaction': {
                      ...?body,
                      'id': 'TX-QR8888',
                      'bookingId': 'BK-QR8888',
                      'status': 'Chờ xác nhận',
                      'staff': 'Cổng Online VietQR',
                    },
                  },
                });
              }
              return _json({'success': true, 'data': {}});
            },
          ),
        );
        await tester.pumpAndSettle();

        // Tap Room 101 -> Đặt Ngay -> enable Breakfast (+200.000 ₫) -> VietQR + 50% (1.350.000 ₫)
        await tester.scrollUntilVisible(
          find.byKey(const Key('room_book_btn_101')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('room_book_btn_101')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_addon_breakfast')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('booking_addon_breakfast')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('booking_addon_breakfast')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('booking_submit_btn')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byKey(const Key('booking_submit_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('booking_submit_btn')));
        await tester.pumpAndSettle();

        // Verify VietQrPaymentScreen UI, hold countdown banner & QR URL
        expect(find.text('THANH TOÁN VIETQR'), findsOneWidget);
        expect(find.text('CỔNG THANH TOÁN CHUẨN NAPAS 24/7'), findsOneWidget);
        expect(
          find.byKey(const Key('vietqr_hold_countdown_banner')),
          findsOneWidget,
        );
        expect(find.text(BankConfig.accountNo), findsOneWidget);
        expect(find.text(BankConfig.accountName), findsOneWidget);
        expect(find.text('1.350.000 ₫'), findsOneWidget);

        final qrWidget = tester.widget<CachedNetworkImage>(
          find.byKey(const Key('vietqr_qr_image')),
        );
        expect(
          qrWidget.imageUrl,
          startsWith(
            '${BankConfig.vietQrBaseUrl}/${BankConfig.bankId}-${BankConfig.accountNo}-${BankConfig.template}.png?amount=1350000&addInfo=DAT%20COC%20BKQR8888',
          ),
        );
        expect(
          VietQrHelper.generateVietQrUrl(
            amount: 1350000,
            content: 'DAT COC BK123',
          ),
          contains('amount=1350000'),
        );

        // Copy STK and Copy Content
        await tester.ensureVisible(
          find.byKey(const Key('vietqr_copy_account_btn')),
        );
        await tester.tap(find.byKey(const Key('vietqr_copy_account_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('vietqr_copy_content_btn')));
        await tester.pumpAndSettle();

        expect(clipboardHistory, hasLength(2));
        expect(clipboardHistory[0], BankConfig.accountNo);
        expect(clipboardHistory[1], 'DAT COC BKQR8888');

        // Confirm transfer complete via confirm-payment Saga endpoint
        await tester.ensureVisible(
          find.byKey(const Key('vietqr_confirm_paid_btn')),
        );
        await tester.tap(find.byKey(const Key('vietqr_confirm_paid_btn')));
        await tester.pumpAndSettle();

        expect(
          callLog,
          [
            'GET_ROOMS',
            'POST_BOOKING',
            'GET_ROOMS',
            'CONFIRM_PAYMENT',
            'GET_ROOMS',
          ],
        );
        expect(capturedIdempotencyKey, isNotNull);
        expect(capturedIdempotencyKey, isNotEmpty);
        expect(capturedBooking?['roomId'], '101');
        expect(capturedBooking?['depositAmount'], 1350000.0);
        expect(capturedBooking?['depositMethod'], 'VietQR');

        expect(capturedTransaction?['method'], 'VietQR');
        expect(capturedTransaction?['amount'], 1350000.0);
        expect(capturedTransaction?['customerName'], 'NGUYỄN VĂN AN');

        // Navigated to "Đơn của tôi"
        expect(find.text('Lịch Sử Đặt Phòng'), findsOneWidget);
      },
    );
  });
}
