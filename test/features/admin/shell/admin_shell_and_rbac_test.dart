import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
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
import 'package:hotel_mobile_app/features/admin/dashboard/admin_dashboard_screen.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/excel_export_service.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/revenue_calculator.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_shell_screen.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeExcelExportService extends ExcelExportService {
  String? exportedPath;
  Uint8List? exportedBytes;

  @override
  Future<String> exportAndShare({
    required HistoricalRevenueData historicalRevenue,
    required List<BookingModel> bookings,
    required List<TransactionModel> transactions,
    List<int>? availableYears,
    String mode = 'summary',
    DateTime? exportedAt,
    bool? isEn,
  }) async {
    exportedBytes = buildWorkbookBytes(
      historicalRevenue: historicalRevenue,
      bookings: bookings,
      transactions: transactions,
      availableYears: availableYears,
      exportedAt: exportedAt,
    );
    exportedPath =
        '/tmp/Grand_Hotel_Bao_Cao_Doanh_Thu_3_Nam_2024_2026.xlsx';
    return exportedPath!;
  }
}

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

  void Function(Map<String, dynamic> eventJson)? onEventCb;
  void Function()? onOpenCb;
  void Function(Object error)? onErrorCb;
  int connectCalls = 0;
  int disconnectCalls = 0;
  bool connectedState = false;

  @override
  bool get isConnected => connectedState;

  @override
  void connect({
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) {
    connectCalls++;
    connectedState = true;
    onEventCb = onEvent;
    onOpenCb = onOpen;
    onErrorCb = onError;
    onOpen?.call();
  }

  void emitEvent(Map<String, dynamic> eventJson) {
    onEventCb?.call(eventJson);
  }

  void emitDisconnect() {
    connectedState = false;
    onErrorCb?.call(StateError('disconnected'));
  }

  @override
  void disconnect() {
    disconnectCalls++;
    connectedState = false;
  }

  @override
  void dispose() {
    disconnect();
  }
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

final _sampleRolesJson = [
  {
    'id': 'ROLE_SYSADMIN',
    'name': 'System Admin',
    'permissions': {
      for (final p in PermissionKeys.all) p: true,
    },
  },
  {
    'id': 'ROLE_ADMIN',
    'name': 'Quản Trị Viên',
    'permissions': {
      PermissionKeys.viewKpi: true,
      PermissionKeys.viewRevenue: true,
      PermissionKeys.manageRooms: true,
      PermissionKeys.roomCheckinCheckout: true,
      PermissionKeys.manageBookings: true,
      PermissionKeys.manageFinances: true,
      PermissionKeys.viewStaff: true,
      PermissionKeys.configPermissions: false,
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
      PermissionKeys.manageFinances: false,
    },
  },
  {
    'id': 'ROLE_CASHIER',
    'name': 'Thu Ngân',
    'permissions': {
      PermissionKeys.viewKpi: true,
      PermissionKeys.viewRevenue: true,
      PermissionKeys.manageRooms: false,
      PermissionKeys.manageBookings: false,
      PermissionKeys.manageFinances: true,
    },
  },
];

final _sampleStaffJson = [
  {
    'id': 'NV-SYS',
    'username': 'sysadmin',
    'fullName': 'TỔNG GIÁM ĐỐC',
    'roleId': 'ROLE_SYSADMIN',
    'roleName': 'System Admin',
    'roles': ['ROLE_SYSADMIN'],
  },
  {
    'id': 'NV-REC',
    'username': 'letan',
    'fullName': 'LỄ TÂN A',
    'roleId': 'ROLE_RECEPTIONIST',
    'roleName': 'Lễ Tân',
    'roles': ['ROLE_RECEPTIONIST'],
  },
  {
    'id': 'NV-CASH',
    'username': 'thungan',
    'fullName': 'THU NGÂN B',
    'roleId': 'ROLE_CASHIER',
    'roleName': 'Thu Ngân',
    'roles': ['ROLE_CASHIER'],
  },
];

final _sampleRoomsJson = [
  {
    'id': '101',
    'name': 'Deluxe Ocean View',
    'type': 'Superior',
    'price': 2000000,
    'status': 'Trống',
  },
  {
    'id': '102',
    'name': 'Royal Suite',
    'type': 'Suite',
    'price': 3500000,
    'status': 'Đang thuê',
  },
];

final _sampleBookingsJson = [
  {
    'id': 'BK-101',
    'customerName': 'Nguyễn Văn An',
    'cccd': '079099001122',
    'roomId': '101',
    'roomName': 'Deluxe Ocean View',
    'checkIn': '2026-03-10',
    'checkOut': '2026-03-12',
    'nights': 2,
    'totalAmount': 4000000,
    'depositAmount': 2000000,
    'paidAmount': 2000000,
    'status': 'Chờ check-in',
  },
  {
    'id': 'BK-102',
    'customerName': 'Trần Thị Bình',
    'cccd': '079099003344',
    'roomId': '102',
    'roomName': 'Royal Suite',
    'checkIn': '2025-03-10',
    'checkOut': '2025-03-11',
    'nights': 1,
    'totalAmount': 3500000,
    'depositAmount': 1750000,
    'paidAmount': 1750000,
    'status': 'Đã hoàn thành',
  },
];

final _sampleTransactionsJson = [
  {
    'id': 'TX-1',
    'bookingId': 'BK-101',
    'customerName': 'Nguyễn Văn An',
    'type': 'Đặt cọc 50%',
    'method': 'VietQR',
    'amount': 2000000,
    'year': 2026,
    'month': 3,
    'status': 'Chờ xác nhận',
  },
  {
    'id': 'TX-2',
    'bookingId': 'BK-101',
    'customerName': 'Nguyễn Văn An',
    'type': 'Thanh toán tiền phòng',
    'method': 'VietQR',
    'amount': 4000000,
    'year': 2026,
    'month': 3,
    'status': 'Đã hoàn tất',
  },
  {
    'id': 'TX-3',
    'bookingId': 'BK-102',
    'customerName': 'Trần Thị Bình',
    'type': 'Thanh toán tiền phòng',
    'method': 'Tiền mặt',
    'amount': 3500000,
    'year': 2025,
    'month': 3,
    'status': 'Đã hoàn tất',
  },
];

ResponseBody _defaultBackendHandler(
  RequestOptions options, {
  required Map<String, dynamic> meUser,
}) {
  return switch (options.path) {
    ApiConstants.authMe => _json({'success': true, 'data': meUser}),
    ApiConstants.publicRooms => _json({'success': true, 'data': _sampleRoomsJson}),
    ApiConstants.publicBookings =>
      _json({'success': true, 'data': _sampleBookingsJson}),
    ApiConstants.publicTransactions =>
      _json({'success': true, 'data': _sampleTransactionsJson}),
    ApiConstants.publicRoles => _json({'success': true, 'data': _sampleRolesJson}),
    ApiConstants.publicStaff => _json({'success': true, 'data': _sampleStaffJson}),
    _ => _json({'success': true, 'data': const []}),
  };
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdminContextNotifier RBAC & Role Simulator', () {
    test('allows only ROLE_SYSADMIN to simulate other staff and auto-redirects forbidden tab', () async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final sysUser = {
        'id': 'NV-SYS',
        'username': 'sysadmin',
        'fullName': 'TỔNG GIÁM ĐỐC',
        'roleId': 'ROLE_SYSADMIN',
        'roleName': 'System Admin',
        'roles': ['ROLE_SYSADMIN'],
      };

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(prefs),
          dioClientProvider.overrideWith((ref) {
            return DioClient(
              secureStorage: storage,
              onUnauthorized: () {},
              httpClientAdapter: _StubAdapter(
                (options) async => _defaultBackendHandler(options, meUser: sysUser),
              ),
            );
          }),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      await container.read(adminContextProvider.notifier).loadStaffAndRoles();

      var ctx = container.read(adminContextProvider);
      expect(ctx.isSysAdminUser, isTrue);
      expect(ctx.canSwitchRoles, isTrue);
      expect(ctx.canAccessAdminTab(AdminTabIds.permissionsConfig), isTrue);
      expect(ctx.checkPermission(PermissionKeys.viewRevenue), isTrue);

      // Select Permissions Config tab, then switch to Receptionist -> auto-redirects to Rooms
      expect(
        container
            .read(adminContextProvider.notifier)
            .selectTab(AdminTabIds.permissionsConfig),
        isTrue,
      );
      await container.read(adminContextProvider.notifier).setActiveStaffId('NV-REC');

      ctx = container.read(adminContextProvider);
      expect(ctx.activeStaffId, 'NV-REC');
      expect(ctx.isSimulatingOtherStaff, isTrue);
      expect(ctx.checkPermission(PermissionKeys.viewRevenue), isFalse);
      expect(ctx.checkPermission(PermissionKeys.manageBookings), isTrue);
      expect(ctx.canAccessAdminTab(AdminTabIds.dashboard), isFalse);
      expect(ctx.canAccessAdminTab(AdminTabIds.financialLedger), isFalse);
      expect(ctx.activeTabId, AdminTabIds.roomsManagement);
    });

    test('blocks non-SysAdmin from switching activeStaffId', () async {
      final storage = _FakeSecureStorage(token: 'admin-jwt');
      final prefs = PrefsService();
      final adminUser = {
        'id': 'NV-ADM',
        'username': 'admin',
        'fullName': 'QUẢN LÝ',
        'roleId': 'ROLE_ADMIN',
        'roleName': 'Quản Trị Viên',
        'roles': ['ROLE_ADMIN'],
      };

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(prefs),
          dioClientProvider.overrideWith((ref) {
            return DioClient(
              secureStorage: storage,
              onUnauthorized: () {},
              httpClientAdapter: _StubAdapter(
                (options) async =>
                    _defaultBackendHandler(options, meUser: adminUser),
              ),
            );
          }),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      await container.read(adminContextProvider.notifier).loadStaffAndRoles();
      await container.read(adminContextProvider.notifier).setActiveStaffId('NV-SYS');

      final ctx = container.read(adminContextProvider);
      expect(ctx.canSwitchRoles, isFalse);
      expect(ctx.activeStaffId, 'NV-ADM');
    });
  });

  group('AdminNotificationsNotifier SSE, 50-item cap, persistence & lifecycle', () {
    test('processes all 5 SSE event types, caps at 50, persists readNotificationIds, and pauses in background', () async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
      final sysUser = {
        'id': 'NV-SYS',
        'username': 'sysadmin',
        'fullName': 'TỔNG GIÁM ĐỐC',
        'roleId': 'ROLE_SYSADMIN',
        'roles': ['ROLE_SYSADMIN'],
      };

      var roomsCalls = 0;
      var bookingsCalls = 0;
      var txCalls = 0;

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(prefs),
          sseClientFactoryProvider.overrideWithValue(() => fakeSse),
          dioClientProvider.overrideWith((ref) {
            return DioClient(
              secureStorage: storage,
              onUnauthorized: () {},
              httpClientAdapter: _StubAdapter((options) async {
                if (options.path == ApiConstants.publicRooms) roomsCalls++;
                if (options.path == ApiConstants.publicBookings) bookingsCalls++;
                if (options.path == ApiConstants.publicTransactions) txCalls++;
                return _defaultBackendHandler(options, meUser: sysUser);
              }),
            );
          }),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      final notifier = container.read(adminNotificationsProvider.notifier);
      await notifier.start(observeLifecycle: false);

      expect(fakeSse.connectCalls, 1);
      expect(container.read(adminNotificationsProvider).isRealtimeConnected, isTrue);

      final beforeRooms = roomsCalls;
      final beforeBookings = bookingsCalls;
      final beforeTx = txCalls;

      // 1. ROOM_UPDATED
      fakeSse.emitEvent({
        'eventId': 'e1',
        'type': 'ROOM_UPDATED',
        'data': {'id': '101', 'name': 'Deluxe', 'status': 'Trống'},
      });
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // 2. BOOKING_CREATED
      fakeSse.emitEvent({
        'eventId': 'e2',
        'type': 'BOOKING_CREATED',
        'data': {'id': 'BK-NEW', 'customerName': 'Lê Hoa', 'roomId': '101', 'totalAmount': 2000000},
      });
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // 3. BOOKING_UPDATED
      fakeSse.emitEvent({
        'eventId': 'e3',
        'type': 'BOOKING_UPDATED',
        'data': {'id': 'BK-NEW', 'customerName': 'Lê Hoa', 'roomId': '101', 'status': 'Đã check-in'},
      });
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // 4. TRANSACTION_CREATED
      fakeSse.emitEvent({
        'eventId': 'e4',
        'type': 'TRANSACTION_CREATED',
        'data': {'id': 'TX-NEW', 'customerName': 'Lê Hoa', 'amount': 1000000, 'status': 'Chờ xác nhận'},
      });
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // 5. TRANSACTION_CONFIRMED
      fakeSse.emitEvent({
        'eventId': 'e5',
        'type': 'TRANSACTION_CONFIRMED',
        'data': {'id': 'TX-NEW', 'customerName': 'Lê Hoa', 'amount': 1000000},
      });
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(roomsCalls, greaterThan(beforeRooms));
      expect(bookingsCalls, greaterThan(beforeBookings));
      expect(txCalls, greaterThan(beforeTx));
      expect(container.read(adminNotificationsProvider).latestToast?.title, 'Đã xác nhận nhận tiền cọc');

      // Verify cap at 50 notifications
      for (var i = 0; i < 55; i++) {
        fakeSse.emitEvent({
          'eventId': 'cap-$i',
          'type': 'ROOM_UPDATED',
          'data': {'id': '101', 'status': 'Đang dọn'},
        });
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final stateAfterCap = container.read(adminNotificationsProvider);
      expect(stateAfterCap.notifications.length, 50);

      // Mark one read and verify SharedPreferences persistence
      final firstId = stateAfterCap.notifications.first.id;
      await notifier.markAsRead(firstId);
      expect(await prefs.readReadNotificationIds(), contains(firstId));

      // Background lifecycle pauses SSE and disconnects
      notifier.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(fakeSse.disconnectCalls, 1);
      expect(container.read(adminNotificationsProvider).isRealtimeConnected, isFalse);

      // Resumed lifecycle reconnects SSE
      notifier.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(fakeSse.connectCalls, 2);

      notifier.stop();
    });
  });

  group('AdminShellScreen, NotificationsSheet & AdminDashboardScreen', () {
    testWidgets('renders AppBar badges, RBAC bottom nav, SysAdmin role simulator, NotificationsSheet & Dashboard charts/Excel', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
      final fakeExcel = _FakeExcelExportService();
      final sysUser = {
        'id': 'NV-SYS',
        'username': 'sysadmin',
        'fullName': 'TỔNG GIÁM ĐỐC',
        'roleId': 'ROLE_SYSADMIN',
        'roleName': 'System Admin',
        'roles': ['ROLE_SYSADMIN'],
      };

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(prefs),
            sseClientFactoryProvider.overrideWithValue(() => fakeSse),
            excelExportServiceProvider.overrideWithValue(fakeExcel),
            dioClientProvider.overrideWith((ref) {
              return DioClient(
                secureStorage: storage,
                onUnauthorized: () =>
                    ref.read(authProvider.notifier).handleSessionExpired(),
                httpClientAdapter: _StubAdapter(
                  (options) async =>
                      _defaultBackendHandler(options, meUser: sysUser),
                ),
              );
            }),
          ],
          child: const GrandHotelApp(),
        ),
      );
      await tester.pumpAndSettle();

      // AdminShellScreen active on Dashboard
      expect(find.byType(AdminShellScreen), findsOneWidget);
      expect(find.byType(AdminDashboardScreen), findsOneWidget);
      expect(find.byKey(const Key('admin_sse_live_dot')), findsOneWidget);
      // 2 seeded unread notifications (1 pending tx + 1 pending booking)
      expect(find.byKey(const Key('admin_notif_unread_badge')), findsOneWidget);

      // Dynamic RBAC BottomNavigationBar displays all 4 bottom tabs + badges
      expect(find.byKey(const Key('bottom_nav_dashboard')), findsOneWidget);
      expect(find.byKey(const Key('bottom_nav_rooms-management')), findsOneWidget);
      expect(find.byKey(const Key('bottom_nav_bookings-management')), findsOneWidget);
      expect(find.byKey(const Key('bottom_nav_financial-ledger')), findsOneWidget);
      expect(find.byKey(const Key('bottom_badge_bookings-management')), findsOneWidget);
      expect(find.byKey(const Key('bottom_badge_financial-ledger')), findsOneWidget);

      // Dashboard renders fl_chart LineChart & PieChart and Top 5 recent bookings
      await tester.scrollUntilVisible(
        find.byType(LineChart),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(LineChart), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(PieChart),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(PieChart), findsOneWidget);

      // Switch Donut mode to Payment Method
      await tester.ensureVisible(find.byKey(const Key('donut_mode_payment')));
      await tester.tap(find.byKey(const Key('donut_mode_payment')));
      await tester.pumpAndSettle();
      expect(find.text('Tỷ Trọng Theo Kênh Thanh Toán'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboard_recent_bookings_card')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('dashboard_recent_bookings_card')), findsOneWidget);

      // Scroll back up to Toolbar and tap Export Excel button
      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboard_export_excel_btn')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('dashboard_export_excel_btn')),
      );
      // Scroll slightly further down/up (ensure content isn't tucked under AppBar)
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_export_excel_btn')));
      await tester.pumpAndSettle();
      expect(fakeExcel.exportedPath, endsWith('.xlsx'));
      expect(fakeExcel.exportedBytes, isNotEmpty);
      // Dismiss toast
      await tester.pump(const Duration(seconds: 4));

      // Open NotificationsSheet
      await tester.tap(find.byKey(const Key('admin_notif_bell_btn')));
      await tester.pumpAndSettle();
      expect(find.text('● Trực tuyến'), findsOneWidget);
      expect(find.text('Tất cả (2)'), findsOneWidget);
      expect(find.text('Chưa đọc (2)'), findsOneWidget);

      // Simulate SSE drop -> pill turns to ● Đồng bộ 8s
      fakeSse.emitDisconnect();
      await tester.pump();
      expect(find.text('● Đồng bộ 8s'), findsOneWidget);

      // Switch to Unread tab & tap notification -> marks read & navigates to Đơn đặt
      await tester.tap(find.byKey(const Key('notif_tab_unread')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chuyển khoản VietQR chờ duyệt'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ Quỹ & Thu Chi'), findsWidgets);

      // Reopen NotificationsSheet and mark all read
      await tester.tap(find.byKey(const Key('admin_notif_bell_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('notif_mark_all_read_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa đọc (0)'), findsOneWidget);
      Navigator.of(tester.element(find.text('Thông Báo Realtime'))).pop();
      await tester.pumpAndSettle();

      // Open Drawer -> verify Role Simulator + Nhân sự + Phân quyền + bottom buttons
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      final drawerScrollable = find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(Scrollable),
      ).first;
      expect(find.byKey(const Key('admin_role_simulator_box')), findsOneWidget);
      expect(find.byKey(const Key('drawer_tab_users-management')), findsOneWidget);
      expect(find.byKey(const Key('drawer_tab_permissions-config')), findsOneWidget);
      expect(find.byKey(const Key('drawer_tab_saga-monitor')), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('drawer_tab_audit-logs')),
        120,
        scrollable: drawerScrollable,
      );
      expect(find.byKey(const Key('drawer_tab_audit-logs')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('admin_logout_btn')),
        120,
        scrollable: drawerScrollable,
      );
      expect(find.byKey(const Key('admin_switch_customer_btn')), findsOneWidget);
      expect(find.byKey(const Key('admin_realtime_badge')), findsOneWidget);
      expect(find.byKey(const Key('admin_sync_btn')), findsNothing);
      expect(find.byKey(const Key('admin_drawer_sync_btn')), findsNothing);
      expect(find.byKey(const Key('admin_logout_btn')), findsOneWidget);

      // Navigate to Drawer-only tab (Nhân sự) — BottomNavigationBar stays safe with unselected items
      await tester.scrollUntilVisible(
        find.byKey(const Key('drawer_tab_users-management')),
        -120,
        scrollable: drawerScrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('drawer_tab_users-management')));
      await tester.tap(find.byKey(const Key('drawer_tab_users-management')));
      await tester.pumpAndSettle();
      expect(find.text('Quản Trị Viên & Nhân Sự'), findsWidgets);

      // Switch Role Simulator to Receptionist (hides Dashboard & Financial Ledger bottom tabs!)
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin_role_simulator_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LỄ TÂN A (Lễ Tân)').last);
      await tester.pumpAndSettle();
      // Drawer header should display simulated staff name
      expect(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('LỄ TÂN A'),
        ),
        findsWidgets,
      );
      Navigator.of(tester.element(find.byType(Drawer))).pop();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bottom_nav_dashboard')), findsNothing);
      expect(find.byKey(const Key('bottom_nav_financial-ledger')), findsNothing);
      expect(find.byKey(const Key('bottom_nav_rooms-management')), findsOneWidget);
      expect(find.byKey(const Key('bottom_nav_bookings-management')), findsOneWidget);
    });

    testWidgets('hides Role Simulator and revenue charts for Receptionist without view_revenue', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'rec-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();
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
                httpClientAdapter: _StubAdapter(
                  (options) async =>
                      _defaultBackendHandler(options, meUser: recUser),
                ),
              );
            }),
          ],
          child: const GrandHotelApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AdminShellScreen), findsOneWidget);
      // Receptionist has no view_kpi / view_revenue, so lands on Rooms tab and sees no charts
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(PieChart), findsNothing);

      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('admin_role_simulator_box')), findsNothing);
      expect(find.byKey(const Key('drawer_tab_permissions-config')), findsNothing);
      expect(find.byKey(const Key('drawer_tab_audit-logs')), findsNothing);
      expect(find.byKey(const Key('drawer_tab_saga-monitor')), findsNothing);
    });
  });
}
