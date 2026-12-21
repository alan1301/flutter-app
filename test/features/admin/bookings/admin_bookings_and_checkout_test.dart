import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/bookings/admin_bookings_screen.dart';
import 'package:hotel_mobile_app/features/admin/bookings/cccd_viewer_sheet.dart';
import 'package:hotel_mobile_app/features/admin/bookings/change_room_sheet.dart';
import 'package:hotel_mobile_app/features/admin/bookings/checkout_billing_screen.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/screens/booking_flow_screen.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _sampleBase64Png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

class _FakeSecureStorage extends SecureStorageService {
  _FakeSecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> clearAll() async => token = null;
}

class _FakeSseClient extends SseClient {
  _FakeSseClient() : super(url: 'http://fake.local/stream');

  @override
  bool get isConnected => true;

  @override
  void connect({
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) {
    onOpen?.call();
  }

  @override
  void disconnect() {}

  @override
  void dispose() {}
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

List<Map<String, dynamic>> _sampleRoles() => [
      {
        'id': 'ROLE_SYSADMIN',
        'name': 'System Admin',
        'permissions': {
          for (final p in PermissionKeys.all) p: true,
        },
      },
      {
        'id': 'ROLE_RECEPTIONIST',
        'name': 'Lễ Tân',
        'permissions': {
          PermissionKeys.viewKpi: false,
          PermissionKeys.viewRevenue: false,
          PermissionKeys.manageRooms: false,
          PermissionKeys.roomCheckinCheckout: true,
          PermissionKeys.manageBookings: true,
          PermissionKeys.createBooking: true,
          PermissionKeys.cancelBooking: true,
          PermissionKeys.manageFinances: false,
        },
      },
    ];

List<Map<String, dynamic>> _sampleRooms() => [
      {
        'id': '101',
        'name': 'Deluxe Ocean',
        'type': 'Standard',
        'price': 1500000,
        'status': RoomStatus.available,
        'maxGuests': 2,
      },
      {
        'id': '102',
        'name': 'Superior Garden',
        'type': 'Superior',
        'price': 2000000,
        'status': RoomStatus.available,
        'maxGuests': 2,
      },
      {
        'id': '201',
        'name': 'Executive Suite',
        'type': 'Suite',
        'price': 3000000,
        'status': RoomStatus.occupied,
        'currentGuest': 'TRẦN MINH ĐỨC',
        'maxGuests': 4,
      },
    ];

List<Map<String, dynamic>> _sampleBookings() => [
      {
        'id': 'BK-101',
        'customerName': 'NGUYỄN THỊ MAI',
        'phone': '0911223344',
        'cccd': '079095001122',
        'cccdDate': '2021-05-10',
        'cccdPlace': 'Cục CSQLHC về TTXH',
        'dob': '1995-03-20',
        'cccdFront': _sampleBase64Png,
        'cccdBack': _sampleBase64Png,
        'roomId': '101',
        'roomName': 'Deluxe Ocean',
        'checkIn': '2026-12-01',
        'checkOut': '2026-12-03',
        'nights': 2,
        'addons': [AddonPrices.breakfastMichelin],
        'minibar': 0,
        'totalAmount': 3400000,
        'depositAmount': 1700000,
        'depositMethod': PaymentMethod.vietQr,
        'paidAmount': 0,
        'remainingAmount': 3400000,
        'status': BookingStatus.pendingCheckIn,
      },
      {
        'id': 'BK-201',
        'customerName': 'TRẦN MINH ĐỨC',
        'phone': '0988776655',
        'cccd': '079092008899',
        'cccdDate': '2020-08-15',
        'cccdPlace': 'Cục CSQLHC về TTXH',
        'dob': '1992-07-08',
        'cccdFront': _sampleBase64Png,
        'cccdBack': _sampleBase64Png,
        'roomId': '201',
        'roomName': 'Executive Suite',
        'checkIn': '2026-12-01',
        'checkOut': '2026-12-03',
        'nights': 2,
        'addons': [
          AddonPrices.breakfastMichelin,
          AddonPrices.airportPickup,
        ],
        'minibar': 350000,
        // 2 * 3,000,000 + 2 * 200,000 + 450,000 + 350,000 = 7,200,000
        'totalAmount': 7200000,
        'depositAmount': 3600000,
        'depositMethod': PaymentMethod.vietQr,
        'paidAmount': 2000000,
        'remainingAmount': 5200000,
        'status': BookingStatus.checkedIn,
      },
      {
        'id': 'BK-301',
        'customerName': 'LÊ HOÀNG NAM',
        'phone': '0909998877',
        'cccd': '079090005544',
        'roomId': '102',
        'roomName': 'Superior Garden',
        'checkIn': '2026-11-20',
        'checkOut': '2026-11-21',
        'nights': 1,
        'totalAmount': 2000000,
        'depositAmount': 1000000,
        'paidAmount': 2000000,
        'remainingAmount': 0,
        'status': BookingStatus.completed,
      },
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CheckoutBillSummary math', () {
    test('computes room + per-night/fixed addons + minibar without double-counting backend total', () {
      const room = RoomModel(
        id: '201',
        name: 'Executive Suite',
        type: 'Suite',
        price: 3000000,
        status: RoomStatus.occupied,
      );

      // Case 1: Backend totalAmount already includes minibar (6,000,000 + 400,000 + 450,000 + 350,000 = 7,200,000)
      const backendBooking = BookingModel(
        id: 'BK-201',
        customerName: 'TRẦN MINH ĐỨC',
        roomId: '201',
        checkIn: '2026-12-01',
        checkOut: '2026-12-03',
        nights: 2,
        addons: [AddonPrices.breakfastMichelin, AddonPrices.airportPickup],
        minibar: 350000,
        totalAmount: 7200000,
        depositAmount: 3600000,
        paidAmount: 2000000,
        remainingAmount: 5200000,
        status: BookingStatus.checkedIn,
      );

      final summary1 = CheckoutBillSummary.compute(
        room: room,
        booking: backendBooking,
      );
      expect(summary1.nights, 2);
      expect(summary1.roomTotal, 6000000);
      expect(summary1.addonsTotal, 850000);
      expect(summary1.minibar, 350000);
      expect(summary1.grandTotal, 7200000);
      expect(summary1.depositPaid, 2000000);
      expect(summary1.pendingDeposit, 1600000);
      expect(summary1.remaining, 5200000);

      // Case 2: Legacy fixture where totalAmount omitted minibar (6,850,000 instead of 7,200,000)
      final legacyBooking = backendBooking.copyWith(totalAmount: 6850000);
      final summary2 = CheckoutBillSummary.compute(
        room: room,
        booking: legacyBooking,
      );
      expect(summary2.grandTotal, 7200000);
      expect(summary2.remaining, 5200000);
    });
  });

  group('AdminBookingsScreen, CccdViewerSheet, Walk-in & CheckoutBillingScreen', () {
    testWidgets('searches, filters, views zoomable CCCD, cancels booking, creates Walk-in with completed TX, and finalizes Checkout', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
      final roomsDb = _sampleRooms();
      final bookingsDb = _sampleBookings();
      final rolesDb = _sampleRoles();
      final txDb = <Map<String, dynamic>>[];

      final sysUser = {
        'id': 'NV-SYS',
        'username': 'sysadmin',
        'fullName': 'TỔNG GIÁM ĐỐC',
        'roleId': 'ROLE_SYSADMIN',
        'roleName': 'System Admin',
        'roles': ['ROLE_SYSADMIN'],
      };

      final postedBookings = <Map<String, dynamic>>[];
      final postedTransactions = <Map<String, dynamic>>[];
      final savedRooms = <Map<String, dynamic>>[];
      final statusUpdates = <Map<String, dynamic>>[];

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            sseClientFactoryProvider.overrideWithValue(() => fakeSse),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () =>
                    ref.read(authProvider.notifier).handleSessionExpired(),
                httpClientAdapter: _StubAdapter((options) async {
                  if (options.path == ApiConstants.authMe) {
                    return _json({'success': true, 'data': sysUser});
                  }
                  if (options.method == 'GET' &&
                      options.path == ApiConstants.publicRooms) {
                    return _json({'success': true, 'data': roomsDb});
                  }
                  if (options.method == 'POST' &&
                      options.path == ApiConstants.publicRooms) {
                    final payload =
                        Map<String, dynamic>.from(options.data as Map);
                    savedRooms.add(payload);
                    final idx =
                        roomsDb.indexWhere((r) => r['id'] == payload['id']);
                    if (idx >= 0) {
                      roomsDb[idx] = payload;
                    } else {
                      roomsDb.add(payload);
                    }
                    return _json({'success': true, 'data': payload});
                  }
                  if (options.method == 'GET' &&
                      options.path == ApiConstants.publicBookings) {
                    return _json({'success': true, 'data': bookingsDb});
                  }
                  if (options.method == 'POST' &&
                      options.path == ApiConstants.publicBookings) {
                    final payload =
                        Map<String, dynamic>.from(options.data as Map);
                    postedBookings.add(payload);
                    bookingsDb.insert(0, payload);
                    final rIdx =
                        roomsDb.indexWhere((r) => r['id'] == payload['roomId']);
                    if (rIdx >= 0 &&
                        payload['status'] == BookingStatus.checkedIn) {
                      roomsDb[rIdx]['status'] = RoomStatus.occupied;
                      roomsDb[rIdx]['currentGuest'] = payload['customerName'];
                    }
                    return _json({'success': true, 'data': payload});
                  }
                  if (options.method == 'PUT' &&
                      options.path.startsWith('${ApiConstants.publicBookings}/')) {
                    final id = options.path.split('/')[3];
                    statusUpdates.add({
                      'id': id,
                      ...options.queryParameters,
                    });
                    final bIdx = bookingsDb.indexWhere((b) => b['id'] == id);
                    if (bIdx >= 0) {
                      final nextStatus =
                          options.queryParameters['status']?.toString();
                      if (nextStatus != null) {
                        bookingsDb[bIdx]['status'] = nextStatus;
                      }
                      if (options.queryParameters['paidAmount'] != null) {
                        bookingsDb[bIdx]['paidAmount'] =
                            options.queryParameters['paidAmount'];
                      }
                      if (options.queryParameters['remainingAmount'] != null) {
                        bookingsDb[bIdx]['remainingAmount'] =
                            options.queryParameters['remainingAmount'];
                      }
                    }
                    return _json({
                      'success': true,
                      'data': bIdx >= 0 ? bookingsDb[bIdx] : const {},
                    });
                  }
                  if (options.method == 'GET' &&
                      options.path == ApiConstants.publicTransactions) {
                    return _json({'success': true, 'data': txDb});
                  }
                  if (options.method == 'POST' &&
                      options.path == ApiConstants.publicTransactions) {
                    final payload =
                        Map<String, dynamic>.from(options.data as Map);
                    postedTransactions.add(payload);
                    txDb.insert(0, payload);
                    return _json({'success': true, 'data': payload});
                  }
                  if (options.path == ApiConstants.publicRoles) {
                    return _json({'success': true, 'data': rolesDb});
                  }
                  if (options.path == ApiConstants.publicStaff) {
                    return _json({'success': true, 'data': [sysUser]});
                  }
                  return _json({'success': true, 'data': const []});
                }),
              );
            }),
          ],
          child: const GrandHotelApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Bookings Management tab
      await tester.tap(find.byKey(const Key('bottom_nav_bookings-management')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminBookingsScreen), findsOneWidget);

      // SysAdmin has view_revenue -> financial block visible
      expect(find.byKey(const Key('admin_booking_money_BK-101')), findsOneWidget);
      expect(find.byKey(const Key('admin_bookings_walkin_btn')), findsOneWidget);

      // Search by CCCD '079092008899' -> matches only BK-201
      await tester.enterText(
        find.byKey(const Key('admin_bookings_search_field')),
        '079092008899',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_booking_card_BK-201')), findsOneWidget);
      expect(find.byKey(const Key('admin_booking_card_BK-101')), findsNothing);

      // Clear search, test 'Đã hoàn thành' chip
      await tester.enterText(
        find.byKey(const Key('admin_bookings_search_field')),
        '',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('admin_bookings_filter_Đã hoàn thành')),
      );
      await tester.tap(find.byKey(const Key('admin_bookings_filter_Đã hoàn thành')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_booking_card_BK-301')), findsOneWidget);
      expect(find.byKey(const Key('admin_booking_card_BK-101')), findsNothing);

      // Back to 'Tất cả' and open CccdViewerSheet for BK-101
      await tester.ensureVisible(
        find.byKey(const Key('admin_bookings_filter_ALL')),
      );
      await tester.tap(find.byKey(const Key('admin_bookings_filter_ALL')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('booking_view_cccd_btn_BK-101')));
      await tester.pumpAndSettle();
      expect(find.byType(CccdViewerSheet), findsOneWidget);
      expect(find.text('079095001122'), findsOneWidget);
      expect(find.text('Cục CSQLHC về TTXH'), findsOneWidget);

      // Tap Front CCCD image -> opens fullscreen InteractiveViewer
      await tester.tap(find.byKey(const Key('cccd_front_card')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cccd_interactive_viewer')), findsOneWidget);
      await tester.tap(find.byKey(const Key('cccd_zoom_close_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cccd_verified_close_btn')));
      await tester.pumpAndSettle();

      // Cancel BK-101 via dialog
      final cancelBtn = find.byKey(const Key('booking_cancel_btn_BK-101'));
      await Scrollable.ensureVisible(
        tester.element(cancelBtn),
        alignment: 0.25,
      );
      await tester.pumpAndSettle();
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy đơn').last);
      await tester.pumpAndSettle();
      expect(
        statusUpdates.any(
          (u) => u['id'] == 'BK-101' && u['status'] == BookingStatus.cancelled,
        ),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 4));
      ScaffoldMessenger.of(
        tester.element(find.byType(AdminBookingsScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Open Walk-in Booking via '+ Đặt Walk-in' FAB
      await tester.tap(find.byKey(const Key('admin_bookings_walkin_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(BookingFlowScreen), findsOneWidget);
      expect(find.byKey(const Key('walkin_room_selector')), findsOneWidget);

      // Verify staff's own name was NOT prefilled
      final nameField = tester.widget<TextFormField>(
        find.byKey(const Key('booking_customer_name_field')),
      );
      expect(nameField.controller?.text, isEmpty);

      // Switch room from 101 to 102 in Walk-in dropdown
      await tester.tap(find.byKey(const Key('walkin_room_selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Phòng 102 - Superior Garden').last);
      await tester.pumpAndSettle();

      // Fill Walk-in guest info & submit (default 50% deposit + VietQR)
      await tester.enterText(
        find.byKey(const Key('booking_customer_name_field')),
        'Phạm Walk In',
      );
      await tester.enterText(
        find.byKey(const Key('booking_phone_field')),
        '0933221100',
      );
      await tester.enterText(
        find.byKey(const Key('booking_cccd_field')),
        '079098007766',
      );
      // Breakfast defaults to false: toggle it explicitly to verify add-on + deposit math
      final breakfastTile = find.byKey(const Key('booking_addon_breakfast'));
      await tester.scrollUntilVisible(
        breakfastTile,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(breakfastTile);
      await tester.pumpAndSettle();
      await tester.tap(breakfastTile);
      await tester.pumpAndSettle();
      final submitWalkInBtn = find.byKey(const Key('booking_submit_btn'));
      await tester.scrollUntilVisible(
        submitWalkInBtn,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(submitWalkInBtn);
      await tester.pumpAndSettle();

      // Walk-in creates Booking with status 'Đã check-in' & Transaction 'Đã hoàn tất'
      expect(postedBookings, hasLength(1));
      expect(postedBookings.first['roomId'], '102');
      expect(postedBookings.first['status'], BookingStatus.checkedIn);
      expect(postedBookings.first['paidAmount'], 1100000); // (2,000,000 + 200,000) * 50%
      expect(postedTransactions, hasLength(1));
      expect(postedTransactions.first['status'], TransactionStatus.completed);
      expect(postedTransactions.first['amount'], 1100000);
      await tester.pump(const Duration(seconds: 4));
      ScaffoldMessenger.of(
        tester.element(find.byType(AdminBookingsScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Back on AdminBookingsScreen: scroll to BK-201 and tap 'Trả phòng & Thu tiền'
      final checkoutBtnFinder =
          find.byKey(const Key('booking_checkout_btn_BK-201'));
      await tester.scrollUntilVisible(
        checkoutBtnFinder,
        200,
        scrollable: find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(Scrollable),
        ),
      );
      await Scrollable.ensureVisible(
        tester.element(checkoutBtnFinder),
        alignment: 0.25,
      );
      await tester.pumpAndSettle();
      await tester.tap(checkoutBtnFinder);
      await tester.pumpAndSettle();

      expect(find.byType(CheckoutBillingScreen), findsOneWidget);
      // Verify itemized lines, pending deposit warning & remaining = 5.200.000 ₫
      expect(find.text('Tiền phòng (Executive Suite)'), findsOneWidget);
      expect(
        find.text('Dịch vụ: ${AddonPrices.breakfastMichelin}'),
        findsOneWidget,
      );
      expect(
        find.text('Dịch vụ: ${AddonPrices.airportPickup}'),
        findsOneWidget,
      );
      expect(find.text('Mini-bar & Dịch vụ phát sinh'), findsOneWidget);
      expect(
        find.byKey(const Key('checkout_pending_deposit_warning')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('checkout_remaining_text')))
            .data,
        '5.200.000 ₫',
      );

      // Verify VietQR dynamic QR URL contains QUYET TOAN BK201 & amount=5200000
      final qrWidget = tester.widget<CachedNetworkImage>(
        find.byKey(const Key('checkout_vietqr_image')),
      );
      expect(qrWidget.imageUrl, contains('amount=5200000'));
      expect(qrWidget.imageUrl, contains('QUYET%20TOAN%20BK201'));
      expect(find.text('Nội dung: QUYET TOAN BK201'), findsOneWidget);

      // Test Cash mode auto-prefill & change calculation
      await tester.ensureVisible(find.byKey(const Key('checkout_method_cash')));
      await tester.tap(find.byKey(const Key('checkout_method_cash')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('checkout_cash_given_field')),
        '6000000',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('checkout_cash_change_text')))
            .data,
        '800.000 ₫',
      );

      // Switch to Credit Card POS & confirm checkout
      await tester.tap(find.byKey(const Key('checkout_method_card')));
      await tester.pumpAndSettle();
      expect(find.text('Thanh Toán Qua Máy Quẹt Thẻ POS'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('checkout_confirm_btn')));
      await tester.tap(find.byKey(const Key('checkout_confirm_btn')));
      await tester.pumpAndSettle();

      // Verify booking updated to Đã hoàn thành with minibar (no client paidAmount/remainingAmount), room set to Đang dọn + null guest, and settlement TX created
      expect(
        statusUpdates.any(
          (u) =>
              u['id'] == 'BK-201' &&
              u['status'] == BookingStatus.completed &&
              u['minibar'] == 350000.0 &&
              u['paidAmount'] == null &&
              u['remainingAmount'] == null,
        ),
        isTrue,
      );
      expect(
        savedRooms.any(
          (r) =>
              r['id'] == '201' &&
              r['status'] == RoomStatus.cleaning &&
              r['currentGuest'] == null,
        ),
        isTrue,
      );
      expect(
        postedTransactions.any(
          (tx) =>
              tx['bookingId'] == 'BK-201' &&
              tx['method'] == PaymentMethod.creditCard &&
              tx['amount'] == 5200000 &&
              tx['status'] == TransactionStatus.completed,
        ),
        isTrue,
      );
    });

    testWidgets('hides financial money block when view_revenue is false and skips settlement TX when remaining is 0', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'rec-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
      final roomsDb = _sampleRooms();
      final bookingsDb = _sampleBookings();
      final rolesDb = _sampleRoles();

      final recUser = {
        'id': 'NV-REC',
        'username': 'letan',
        'fullName': 'LỄ TÂN A',
        'roleId': 'ROLE_RECEPTIONIST',
        'roleName': 'Lễ Tân',
        'roles': ['ROLE_RECEPTIONIST'],
      };

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            sseClientFactoryProvider.overrideWithValue(() => fakeSse),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () {},
                httpClientAdapter: _StubAdapter((options) async {
                  return switch (options.path) {
                    ApiConstants.authMe => _json({'success': true, 'data': recUser}),
                    ApiConstants.publicRooms => _json({'success': true, 'data': roomsDb}),
                    ApiConstants.publicBookings =>
                      _json({'success': true, 'data': bookingsDb}),
                    ApiConstants.publicRoles => _json({'success': true, 'data': rolesDb}),
                    ApiConstants.publicStaff =>
                      _json({'success': true, 'data': [recUser]}),
                    _ => _json({'success': true, 'data': const []}),
                  };
                }),
              );
            }),
          ],
          child: const GrandHotelApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bottom_nav_bookings-management')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminBookingsScreen), findsOneWidget);

      // Receptionist lacks view_revenue -> money container must be hidden
      expect(find.byKey(const Key('admin_booking_card_BK-101')), findsOneWidget);
      expect(find.byKey(const Key('admin_booking_money_BK-101')), findsNothing);
      // Still sees Xem CCCD, Check-in, Hủy đơn
      expect(find.byKey(const Key('booking_view_cccd_btn_BK-101')), findsOneWidget);
      expect(find.byKey(const Key('booking_checkin_btn_BK-101')), findsOneWidget);
      expect(find.byKey(const Key('booking_cancel_btn_BK-101')), findsOneWidget);

      // Direct unit/widget test for CheckoutBillingScreen when remaining == 0 -> no POST /transactions
      final zeroRemTxCalls = <Map<String, dynamic>>[];
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () {},
                httpClientAdapter: _StubAdapter((options) async {
                  if (options.method == 'POST' &&
                      options.path == ApiConstants.publicTransactions) {
                    zeroRemTxCalls
                        .add(Map<String, dynamic>.from(options.data as Map));
                  }
                  if (options.method == 'PUT' &&
                      options.path.startsWith('${ApiConstants.publicBookings}/')) {
                    return _json({'success': true, 'data': bookingsDb[2]});
                  }
                  if (options.method == 'POST' &&
                      options.path == ApiConstants.publicRooms) {
                    return _json({'success': true, 'data': options.data});
                  }
                  return _json({'success': true, 'data': const []});
                }),
              );
            }),
          ],
          child: MaterialApp(
            home: CheckoutBillingScreen(
              args: CheckoutBillingArgs(
                room: RoomModel.fromJson(roomsDb[1]),
                booking: BookingModel.fromJson(bookingsDb[2]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('checkout_remaining_text')))
            .data,
        '0 ₫',
      );
      await tester.ensureVisible(find.byKey(const Key('checkout_confirm_btn')));
      await tester.tap(find.byKey(const Key('checkout_confirm_btn')));
      await tester.pumpAndSettle();
      expect(zeroRemTxCalls, isEmpty);
    });

    testWidgets('supports pendingPaymentVerification chip, ChangeRoomSheet, and cash shortfall guard', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final roomsDb = _sampleRooms();
      final bookingsDb = [
        ..._sampleBookings(),
        {
          'id': 'BK-PV-1',
          'customerName': 'ĐẶNG THANH TÂM',
          'phone': '0912000111',
          'cccd': '079099009999',
          'roomId': '101',
          'roomName': 'Deluxe Ocean',
          'checkIn': '2026-12-05',
          'checkOut': '2026-12-07',
          'nights': 2,
          'totalAmount': 3000000,
          'depositAmount': 1500000,
          'paidAmount': 0,
          'remainingAmount': 3000000,
          'status': BookingStatus.pendingPaymentVerification,
        },
      ];
      String? changedRoomTarget;

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            sseClientFactoryProvider.overrideWithValue(() => _FakeSseClient()),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () {},
                httpClientAdapter: _StubAdapter((options) async {
                  if (options.path == ApiConstants.authMe) {
                    return _json({
                      'success': true,
                      'data': {
                        'id': 'NV-SYS',
                        'username': 'sysadmin',
                        'fullName': 'SysAdmin',
                        'roleId': 'ROLE_SYSADMIN',
                        'roles': ['ROLE_SYSADMIN'],
                      },
                    });
                  }
                  if (options.path == ApiConstants.publicRoles) {
                    return _json({'success': true, 'data': _sampleRoles()});
                  }
                  if (options.path == ApiConstants.publicStaff) {
                    return _json({'success': true, 'data': const []});
                  }
                  if (options.path == ApiConstants.publicRooms) {
                    return _json({'success': true, 'data': roomsDb});
                  }
                  if (options.path == ApiConstants.publicBookings &&
                      options.method == 'GET') {
                    return _json({'success': true, 'data': bookingsDb});
                  }
                  if (options.path ==
                          ApiConstants.publicBookingChangeRoom('BK-PV-1') &&
                      options.method == 'PUT') {
                    changedRoomTarget =
                        options.queryParameters['targetRoomId']?.toString();
                    bookingsDb.last['roomId'] = changedRoomTarget;
                    return _json({'success': true, 'data': bookingsDb.last});
                  }
                  return _json({'success': true, 'data': const []});
                }),
              );
            }),
          ],
          child: const GrandHotelApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bottom_nav_bookings-management')));
      await tester.pumpAndSettle();

      final pendingChip = find.byKey(
        const Key('admin_bookings_filter_${BookingStatus.pendingPaymentVerification}'),
      );
      expect(find.byKey(const Key('admin_bookings_pending_deposit_banner')), findsOneWidget);
      await tester.ensureVisible(pendingChip);
      await tester.tap(pendingChip);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_booking_card_BK-PV-1')), findsOneWidget);
      expect(find.byKey(const Key('booking_pending_verify_pill_BK-PV-1')), findsOneWidget);
      expect(find.byKey(const Key('booking_checkin_btn_BK-PV-1')), findsOneWidget);
      expect(find.byKey(const Key('booking_cancel_btn_BK-PV-1')), findsOneWidget);

      final changeRoomBtn =
          find.byKey(const Key('booking_change_room_btn_BK-PV-1'));
      await Scrollable.ensureVisible(
        tester.element(changeRoomBtn),
        alignment: 0.25,
      );
      await tester.pumpAndSettle();
      await tester.tap(changeRoomBtn);
      await tester.pumpAndSettle();
      expect(find.byType(ChangeRoomSheet), findsOneWidget);
      await tester.tap(find.byKey(const Key('change_room_submit_btn')));
      await tester.pumpAndSettle();
      expect(changedRoomTarget, '102');

      // Cash shortfall disables confirm button on CheckoutBillingScreen
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () {},
                httpClientAdapter: _StubAdapter((options) async =>
                    _json({'success': true, 'data': const []})),
              );
            }),
          ],
          child: MaterialApp(
            home: CheckoutBillingScreen(
              args: CheckoutBillingArgs(
                room: RoomModel.fromJson(roomsDb[2]),
                booking: BookingModel.fromJson(bookingsDb[1]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('checkout_method_cash')));
      await tester.tap(find.byKey(const Key('checkout_method_cash')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('checkout_cash_given_field')),
        '1000',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Khách đưa còn thiếu'), findsOneWidget);
    });
  });
}
