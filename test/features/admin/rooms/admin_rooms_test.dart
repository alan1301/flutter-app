import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/bookings/checkout_billing_screen.dart';
import 'package:hotel_mobile_app/features/admin/rooms/admin_rooms_screen.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/screens/booking_flow_screen.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

List<Map<String, dynamic>> _buildSampleRoles() => [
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
          PermissionKeys.manageRooms: false,
          PermissionKeys.roomCheckinCheckout: true,
          PermissionKeys.createBooking: true,
          PermissionKeys.roomCleaning: false,
          PermissionKeys.manageBookings: true,
          PermissionKeys.cancelBooking: true,
          PermissionKeys.viewRevenue: false,
        },
      },
      {
        'id': 'ROLE_HOUSEKEEPING',
        'name': 'Buồng Phòng',
        'permissions': {
          PermissionKeys.manageRooms: false,
          PermissionKeys.roomCheckinCheckout: false,
          PermissionKeys.createBooking: false,
          PermissionKeys.roomCleaning: true,
          PermissionKeys.manageBookings: false,
        },
      },
    ];

List<Map<String, dynamic>> _buildSampleRooms() => [
      {
        'id': '101',
        'name': 'Deluxe Hướng Phố',
        'type': 'Standard',
        'price': 1500000,
        'status': RoomStatus.available,
        'maxGuests': 2,
      },
      {
        'id': '201',
        'name': 'Superior Ocean',
        'type': 'Superior',
        'price': 2400000,
        'status': RoomStatus.reserved,
        'currentGuest': 'LÊ THỊ HOA',
        'maxGuests': 2,
      },
      {
        'id': '301',
        'name': 'Executive Suite',
        'type': 'Suite',
        'price': 4200000,
        'status': RoomStatus.occupied,
        'currentGuest': 'NGUYỄN VĂN AN',
        'maxGuests': 4,
      },
      {
        'id': '401',
        'name': 'Presidential Villa',
        'type': 'Villa',
        'price': 9000000,
        'status': RoomStatus.cleaning,
        'currentGuest': 'PHẠM MINH',
        'maxGuests': 6,
      },
    ];

List<Map<String, dynamic>> _buildSampleBookings() => [
      {
        'id': 'BK-201',
        'customerName': 'LÊ THỊ HOA',
        'phone': '0901112233',
        'cccd': '079099002211',
        'roomId': '201',
        'roomName': 'Superior Ocean',
        'checkIn': '2026-12-01',
        'checkOut': '2026-12-03',
        'nights': 2,
        'totalAmount': 4800000,
        'depositAmount': 2400000,
        'paidAmount': 2400000,
        'remainingAmount': 2400000,
        'status': BookingStatus.pendingCheckIn,
      },
      {
        'id': 'BK-301',
        'customerName': 'NGUYỄN VĂN AN',
        'phone': '0904445566',
        'cccd': '079099003344',
        'roomId': '301',
        'roomName': 'Executive Suite',
        'checkIn': '2026-12-01',
        'checkOut': '2026-12-03',
        'nights': 2,
        'totalAmount': 8400000,
        'depositAmount': 4200000,
        'paidAmount': 4200000,
        'remainingAmount': 4200000,
        'status': BookingStatus.checkedIn,
      },
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdminRoomsScreen & CreateRoomSheet', () {
    testWidgets('filters rooms by search query and status chips, executes 1-tap actions, and validates/creates new room', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
      final roomsDb = _buildSampleRooms();
      final bookingsDb = _buildSampleBookings();
      final rolesDb = _buildSampleRoles();

      final sysUser = {
        'id': 'NV-SYS',
        'username': 'sysadmin',
        'fullName': 'TỔNG GIÁM ĐỐC',
        'roleId': 'ROLE_SYSADMIN',
        'roleName': 'System Admin',
        'roles': ['ROLE_SYSADMIN'],
      };

      final savedRoomCalls = <Map<String, dynamic>>[];
      final statusUpdateCalls = <({String id, String? status})>[];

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
                    savedRoomCalls.add(payload);
                    final idx =
                        roomsDb.indexWhere((r) => r['id'] == payload['id']);
                    if (idx >= 0) {
                      roomsDb[idx] = payload;
                    } else {
                      roomsDb.add(payload);
                    }
                    return _json({'success': true, 'data': payload});
                  }
                  if (options.method == 'DELETE' &&
                      options.path.startsWith('${ApiConstants.publicRooms}/')) {
                    final id = options.path.split('/').last;
                    roomsDb.removeWhere((r) => r['id'] == id);
                    return _json({'success': true, 'data': null});
                  }
                  if (options.method == 'GET' &&
                      options.path == ApiConstants.publicBookings) {
                    return _json({'success': true, 'data': bookingsDb});
                  }
                  if (options.method == 'PUT' &&
                      options.path.startsWith('${ApiConstants.publicBookings}/')) {
                    final id = options.path.split('/')[3];
                    final nextStatus =
                        options.queryParameters['status']?.toString();
                    statusUpdateCalls.add((id: id, status: nextStatus));
                    final bIdx = bookingsDb.indexWhere((b) => b['id'] == id);
                    if (bIdx >= 0) {
                      bookingsDb[bIdx]['status'] = nextStatus;
                      final roomId = bookingsDb[bIdx]['roomId'];
                      final rIdx = roomsDb.indexWhere((r) => r['id'] == roomId);
                      if (rIdx >= 0 && nextStatus == BookingStatus.checkedIn) {
                        roomsDb[rIdx]['status'] = RoomStatus.occupied;
                      }
                    }
                    return _json({
                      'success': true,
                      'data': bIdx >= 0 ? bookingsDb[bIdx] : const {},
                    });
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

      // Switch to Rooms Management tab
      await tester.tap(find.byKey(const Key('bottom_nav_rooms-management')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminRoomsScreen), findsOneWidget);
      expect(find.byKey(const Key('admin_rooms_add_fab')), findsOneWidget);

      // All 4 rooms exist; verify card 101 & 201 and action buttons
      expect(find.byKey(const Key('admin_room_card_101')), findsOneWidget);
      expect(find.byKey(const Key('room_action_checkin_101')), findsOneWidget);
      expect(
        find.byKey(const Key('room_action_confirm_checkin_201')),
        findsOneWidget,
      );

      // Filter by 'Đang thuê'
      await tester.tap(find.byKey(const Key('admin_rooms_filter_Đang thuê')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_room_card_301')), findsOneWidget);
      expect(find.byKey(const Key('admin_room_card_101')), findsNothing);
      expect(find.byKey(const Key('room_action_checkout_301')), findsOneWidget);

      // Filter by 'Đang dọn' and tap 'Đã Dọn Xong' on room 401
      await tester.ensureVisible(
        find.byKey(const Key('admin_rooms_filter_Đang dọn')),
      );
      await tester.tap(find.byKey(const Key('admin_rooms_filter_Đang dọn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_room_card_401')), findsOneWidget);
      await tester.tap(find.byKey(const Key('room_action_clean_401')));
      await tester.pumpAndSettle();
      expect(
        savedRoomCalls.any(
          (c) =>
              c['id'] == '401' &&
              c['status'] == RoomStatus.available &&
              c['currentGuest'] == null,
        ),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 4));

      // Back to 'Tất cả' and search by '201'
      await tester.ensureVisible(
        find.byKey(const Key('admin_rooms_filter_ALL')),
      );
      await tester.tap(find.byKey(const Key('admin_rooms_filter_ALL')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('admin_rooms_search_field')),
        '201',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_room_card_201')), findsOneWidget);
      expect(find.byKey(const Key('admin_room_card_101')), findsNothing);

      // Tap 'Giao Chìa Khóa' on room 201
      await tester.tap(find.byKey(const Key('room_action_confirm_checkin_201')));
      await tester.pumpAndSettle();
      expect(
        statusUpdateCalls.any(
          (c) => c.id == 'BK-201' && c.status == BookingStatus.checkedIn,
        ),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 4));

      // Clear search and test CreateRoomSheet duplicate validation + creation
      await tester.enterText(
        find.byKey(const Key('admin_rooms_search_field')),
        '',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_rooms_add_fab')));
      await tester.pumpAndSettle();

      // Enter duplicate room id '101'
      await tester.enterText(
        find.byKey(const Key('create_room_id_field')),
        '101',
      );
      await tester.enterText(
        find.byKey(const Key('create_room_name_field')),
        'Duplicate Room',
      );
      await tester.enterText(
        find.byKey(const Key('create_room_price_field')),
        '2000000',
      );
      await tester.tap(find.byKey(const Key('create_room_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Phòng số 101 đã tồn tại.'), findsOneWidget);

      // Fix room id to '505' and submit
      await tester.enterText(
        find.byKey(const Key('create_room_id_field')),
        '505',
      );
      await tester.enterText(
        find.byKey(const Key('create_room_name_field')),
        'Horizon Sunset Suite',
      );
      await tester.tap(find.byKey(const Key('create_room_submit_btn')));
      await tester.pumpAndSettle();
      expect(
        savedRoomCalls.any(
          (c) => c['id'] == '505' && c['name'] == 'Horizon Sunset Suite',
        ),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 4));

      // Tap 'Check-in Walk-in' on room 101 -> navigates to BookingFlowScreen(isWalkIn: true)
      await tester.ensureVisible(
        find.byKey(const Key('admin_rooms_filter_Trống')),
      );
      await tester.tap(find.byKey(const Key('admin_rooms_filter_Trống')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room_action_checkin_101')));
      await tester.pumpAndSettle();
      expect(find.byType(BookingFlowScreen), findsOneWidget);
      expect(find.text('ĐẶT PHÒNG WALK-IN'), findsOneWidget);

      // Pop back and test 'Trả Phòng & Bill' on room 301 -> CheckoutBillingScreen
      Navigator.of(tester.element(find.byType(BookingFlowScreen))).pop();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('admin_rooms_filter_Đang thuê')),
      );
      await tester.tap(find.byKey(const Key('admin_rooms_filter_Đang thuê')));
      await tester.pumpAndSettle();
      final checkout301Btn =
          find.byKey(const Key('room_action_checkout_301'));
      await tester.scrollUntilVisible(
        checkout301Btn,
        200,
        scrollable: find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(Scrollable),
        ),
      );
      await Scrollable.ensureVisible(
        tester.element(checkout301Btn),
        alignment: 0.25,
      );
      await tester.pumpAndSettle();
      await tester.tap(checkout301Btn);
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutBillingScreen), findsOneWidget);
    });

    testWidgets('enforces RBAC: hides FAB/delete/cleaning for Receptionist and shows only cleaning for Housekeeping', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'rec-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
      final roomsDb = _buildSampleRooms();
      final bookingsDb = _buildSampleBookings();
      final rolesDb = _buildSampleRoles();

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

      // Receptionist lands on Rooms Management tab directly
      expect(find.byType(AdminRoomsScreen), findsOneWidget);
      // No manage_rooms -> FAB and delete icon hidden
      expect(find.byKey(const Key('admin_rooms_add_fab')), findsNothing);
      expect(find.byKey(const Key('room_action_delete_101')), findsNothing);
      // Can Walk-in & Giao Chìa Khóa
      expect(find.byKey(const Key('room_action_checkin_101')), findsOneWidget);
      expect(
        find.byKey(const Key('room_action_confirm_checkin_201')),
        findsOneWidget,
      );
      // Filter 'Đang dọn': Receptionist has no room_cleaning -> no 'Đã Dọn Xong' button
      await tester.ensureVisible(
        find.byKey(const Key('admin_rooms_filter_Đang dọn')),
      );
      await tester.tap(find.byKey(const Key('admin_rooms_filter_Đang dọn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_room_card_401')), findsOneWidget);
      expect(find.byKey(const Key('room_action_clean_401')), findsNothing);

      // Now test Housekeeping (only room_cleaning)
      final hkStorage = _FakeSecureStorage(token: 'hk-jwt');
      final hkUser = {
        'id': 'NV-HK',
        'username': 'buongphong',
        'fullName': 'BUỒNG PHÒNG',
        'roleId': 'ROLE_HOUSEKEEPING',
        'roleName': 'Buồng Phòng',
        'roles': ['ROLE_HOUSEKEEPING'],
      };

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(hkStorage),
            prefsServiceProvider.overrideWithValue(prefs),
            sseClientFactoryProvider.overrideWithValue(() => _FakeSseClient()),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: hkStorage,
                onUnauthorized: () {},
                httpClientAdapter: _StubAdapter((options) async {
                  return switch (options.path) {
                    ApiConstants.authMe => _json({'success': true, 'data': hkUser}),
                    ApiConstants.publicRooms => _json({'success': true, 'data': roomsDb}),
                    ApiConstants.publicBookings =>
                      _json({'success': true, 'data': bookingsDb}),
                    ApiConstants.publicRoles => _json({'success': true, 'data': rolesDb}),
                    ApiConstants.publicStaff =>
                      _json({'success': true, 'data': [hkUser]}),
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

      expect(find.byType(AdminRoomsScreen), findsOneWidget);
      expect(find.byKey(const Key('admin_rooms_add_fab')), findsNothing);
      expect(find.byKey(const Key('room_action_checkin_101')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const Key('admin_rooms_filter_Đang dọn')),
      );
      await tester.tap(find.byKey(const Key('admin_rooms_filter_Đang dọn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room_action_clean_401')), findsOneWidget);
    });

    testWidgets('shows Walk-in with OR permission, protects active booking rooms from delete, and searches by guest', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'adm-jwt');
      final prefs = PrefsService();
      final roomsDb = _buildSampleRooms();
      final bookingsDb = [
        ..._buildSampleBookings(),
        {
          'id': 'BK-HOLD-101',
          'customerName': 'TRẦN ĐẶT GIỮ',
          'roomId': '101',
          'roomName': 'Deluxe Hướng Phố',
          'checkIn': '2026-12-10',
          'checkOut': '2026-12-12',
          'nights': 2,
          'status': BookingStatus.holding,
        },
      ];
      final rolesDb = [
        {
          'id': 'ROLE_ADMIN',
          'name': 'Admin',
          'permissions': {
            PermissionKeys.manageRooms: true,
            PermissionKeys.createBooking: true,
            PermissionKeys.roomCheckinCheckout: false,
            PermissionKeys.manageBookings: true,
          },
        },
      ];
      final adminUser = {
        'id': 'NV-ADM',
        'username': 'admin',
        'fullName': 'QUẢN LÝ',
        'roleId': 'ROLE_ADMIN',
        'roles': ['ROLE_ADMIN'],
      };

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
                  return switch (options.path) {
                    ApiConstants.authMe => _json({'success': true, 'data': adminUser}),
                    ApiConstants.publicRooms => _json({'success': true, 'data': roomsDb}),
                    ApiConstants.publicBookings =>
                      _json({'success': true, 'data': bookingsDb}),
                    ApiConstants.publicRoles => _json({'success': true, 'data': rolesDb}),
                    ApiConstants.publicStaff =>
                      _json({'success': true, 'data': [adminUser]}),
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

      // Walk-in button visible with createBooking ONLY (OR permission)
      expect(find.byKey(const Key('room_action_checkin_101')), findsOneWidget);
      // Room 101 is available but has an active holding booking -> delete disabled
      final deleteBtn101 = tester.widget<IconButton>(
        find.byKey(const Key('room_action_delete_101')),
      );
      expect(deleteBtn101.onPressed, isNull);

      // Search by currentGuest finds room 301
      await tester.enterText(
        find.byKey(const Key('admin_rooms_search_field')),
        'NGUYỄN VĂN AN',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_room_card_301')), findsOneWidget);
      expect(find.byKey(const Key('admin_room_card_101')), findsNothing);
    });
  });
}
