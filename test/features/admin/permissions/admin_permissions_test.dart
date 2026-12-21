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
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/admin_audit_logs_screen.dart';
import 'package:hotel_mobile_app/features/admin/bookings/admin_bookings_screen.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/admin_dashboard_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/admin_ledger_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/admin_permissions_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/create_role_sheet.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/rooms/admin_rooms_screen.dart';
import 'package:hotel_mobile_app/features/admin/saga/admin_saga_monitor_screen.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_shell_screen.dart';
import 'package:hotel_mobile_app/features/admin/staff/admin_staff_screen.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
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

List<Map<String, dynamic>> _buildRolesWithDuplicates() => [
      {
        'id': 'ROLE_SYSADMIN',
        'name': 'System Admin',
        'description': 'Toàn quyền quản trị hệ thống',
        'badgeColor': '#D4AF37',
        'permissions': {
          for (final p in PermissionKeys.all) p: true,
        },
      },
      {
        'id': 'ADMIN',
        'name': 'Admin legacy',
        'description': 'Legacy',
        'badgeColor': '#64748b',
        'permissions': {
          PermissionKeys.viewKpi: true,
        },
      },
      {
        'id': 'ROLE_ADMIN',
        'name': 'Quản Trị Viên',
        'description': 'Điều hành vận hành khách sạn',
        'badgeColor': '#8B5CF6',
        'permissions': {
          PermissionKeys.viewKpi: true,
          PermissionKeys.viewRevenue: true,
          PermissionKeys.manageRooms: true,
          PermissionKeys.roomCheckinCheckout: true,
          PermissionKeys.manageBookings: true,
          PermissionKeys.manageFinances: true,
          PermissionKeys.viewStaff: true,
          PermissionKeys.manageStaff: true,
          PermissionKeys.configPermissions: true,
        },
      },
      {
        'id': 'ROLE_RECEPTIONIST',
        'name': 'Lễ Tân',
        'description': 'Check-in, check-out & đơn đặt phòng',
        'badgeColor': '#0284c7',
        'permissions': {
          PermissionKeys.roomCheckinCheckout: true,
          PermissionKeys.manageBookings: true,
          PermissionKeys.createBooking: true,
          PermissionKeys.manageFinances: false,
        },
      },
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdminPermissionsScreen & CreateRoleSheet', () {
    testWidgets('dedupes roles, toggles switches across 6 groups, resets from server, creates role, and saves via PUT', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final rolesDb = _buildRolesWithDuplicates();
      final putPaths = <String>[];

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
                onUnauthorized: () =>
                    ref.read(authProvider.notifier).handleSessionExpired(),
                httpClientAdapter: _StubAdapter((options) async {
                  if (options.path == ApiConstants.authMe) {
                    return _json({
                      'success': true,
                      'data': {
                        'id': 'NV-SYS',
                        'username': 'sysadmin',
                        'fullName': 'TỔNG GIÁM ĐỐC',
                        'roleId': 'ROLE_SYSADMIN',
                        'roles': ['ROLE_SYSADMIN'],
                      },
                    });
                  }
                  if (options.path == ApiConstants.publicRoles &&
                      options.method == 'GET') {
                    return _json({'success': true, 'data': rolesDb});
                  }
                  if (options.path.startsWith('${ApiConstants.publicRoles}/') &&
                      options.method == 'PUT') {
                    putPaths.add(options.path);
                    final payload = Map<String, dynamic>.from(
                      options.data as Map,
                    );
                    final id = payload['id'].toString();
                    final idx = rolesDb.indexWhere((r) => r['id'] == id);
                    if (idx >= 0) {
                      rolesDb[idx] = payload;
                    } else {
                      rolesDb.add(payload);
                    }
                    return _json({'success': true, 'data': payload});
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

      // Navigate via Drawer to Cấu Hình Phân Quyền
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      final permDrawerItem =
          find.byKey(const Key('drawer_tab_permissions-config'));
      final drawerScrollable = find
          .descendant(
            of: find.byType(Drawer),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.drag(drawerScrollable, const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.ensureVisible(permDrawerItem);
      await tester.pumpAndSettle();
      await tester.tap(permDrawerItem);
      await tester.pumpAndSettle();
      expect(find.byType(AdminPermissionsScreen), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(GrandHotelApp)),
      );

      // DedupeRoles collapsed ADMIN + ROLE_ADMIN -> 3 roles
      expect(container.read(rolesProvider).roles.length, 3);
      expect(
        find.byKey(const Key('perm_role_chip_ROLE_SYSADMIN')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('perm_role_chip_ROLE_ADMIN')), findsOneWidget);
      expect(
        find.byKey(const Key('perm_role_chip_ROLE_RECEPTIONIST')),
        findsOneWidget,
      );

      final verticalListScrollable = find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first;

      // All 6 permission groups rendered
      for (final group in kPermissionGroups) {
        await tester.scrollUntilVisible(
          find.text(group.groupName),
          200,
          scrollable: verticalListScrollable,
        );
        expect(find.text(group.groupName), findsOneWidget);
      }

      // Scroll back to top and select ROLE_RECEPTIONIST chip
      await tester.scrollUntilVisible(
        find.byKey(const Key('perm_role_chip_ROLE_RECEPTIONIST')),
        -250,
        scrollable: verticalListScrollable,
      );
      await tester.ensureVisible(
        find.byKey(const Key('perm_role_chip_ROLE_RECEPTIONIST')),
      );
      await tester.tap(
        find.byKey(const Key('perm_role_chip_ROLE_RECEPTIONIST')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Check-in, check-out & đơn đặt phòng'),
        findsOneWidget,
      );

      // Toggle manage_finances switch ON -> marks unsaved changes
      final financeSwitch = find.byKey(
        const Key('perm_switch_ROLE_RECEPTIONIST_manage_finances'),
      );
      await tester.scrollUntilVisible(
        financeSwitch,
        200,
        scrollable: verticalListScrollable,
      );
      await tester.tap(financeSwitch);
      await tester.pumpAndSettle();
      expect(container.read(rolesProvider).hasUnsavedChanges, isTrue);

      // Scroll up and tap Khôi phục từ Server -> discards toggle
      await tester.scrollUntilVisible(
        find.byKey(const Key('perm_reset_server_btn')),
        -250,
        scrollable: verticalListScrollable,
      );
      await tester.drag(verticalListScrollable, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('perm_reset_server_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('perm_reset_dialog_ok_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(container.read(rolesProvider).hasUnsavedChanges, isFalse);

      // Toggle again and save via PUT /public/roles/{id}
      await tester.scrollUntilVisible(
        financeSwitch,
        200,
        scrollable: verticalListScrollable,
      );
      await tester.tap(financeSwitch);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('perm_save_btn')),
        -250,
        scrollable: verticalListScrollable,
      );
      await tester.drag(verticalListScrollable, const Offset(0, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('perm_save_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(
        putPaths,
        contains(ApiConstants.publicRoleById('ROLE_RECEPTIONIST')),
      );
      expect(container.read(rolesProvider).hasUnsavedChanges, isFalse);

      // Create new role via CreateRoleSheet
      await tester.ensureVisible(find.byKey(const Key('perm_create_role_btn')));
      await tester.tap(find.byKey(const Key('perm_create_role_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(CreateRoleSheet), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('create_role_name_field')),
        'Quản Lý F&B',
      );
      await tester.enterText(
        find.byKey(const Key('create_role_id_field')),
        'fnb_manager',
      );
      await tester.pumpAndSettle();
      expect(find.text('ROLE_FNB_MANAGER'), findsOneWidget);

      await tester.tap(find.byKey(const Key('role_color_swatch_#10B981')));
      await tester.enterText(
        find.byKey(const Key('create_role_desc_field')),
        'Phụ trách nhà hàng & quầy bar',
      );
      await tester.ensureVisible(find.byKey(const Key('create_role_submit_btn')));
      await tester.tap(find.byKey(const Key('create_role_submit_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      expect(
        putPaths,
        contains(ApiConstants.publicRoleById('ROLE_FNB_MANAGER')),
      );
      expect(
        find.byKey(const Key('perm_role_chip_ROLE_FNB_MANAGER')),
        findsOneWidget,
      );
      expect(find.text('Phụ trách nhà hàng & quầy bar'), findsOneWidget);
    });
  });

  group('Complete AdminShellScreen & AppRouter Wiring (All 6 Admin Screens)', () {
    testWidgets('navigates all 6 real Admin screens in AdminShellScreen and supports /admin/* routes', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final fakeSse = _FakeSseClient();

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
                  return switch (options.path) {
                    ApiConstants.authMe => _json({
                        'success': true,
                        'data': {
                          'id': 'NV-SYS',
                          'username': 'sysadmin',
                          'fullName': 'TỔNG GIÁM ĐỐC',
                          'roleId': 'ROLE_SYSADMIN',
                          'roles': ['ROLE_SYSADMIN'],
                        },
                      }),
                    ApiConstants.publicRoles => _json({
                        'success': true,
                        'data': _buildRolesWithDuplicates(),
                      }),
                    ApiConstants.publicStaff => _json({
                        'success': true,
                        'data': [
                          {
                            'id': 'NV-SYS',
                            'username': 'sysadmin',
                            'fullName': 'TỔNG GIÁM ĐỐC',
                            'roleId': 'ROLE_SYSADMIN',
                            'roles': ['ROLE_SYSADMIN'],
                            'status': 'active',
                            'active': true,
                          },
                        ],
                      }),
                    ApiConstants.publicRooms => _json({
                        'success': true,
                        'data': [
                          {
                            'id': '101',
                            'name': 'Deluxe',
                            'type': 'Standard',
                            'price': 1500000,
                            'status': 'Trống',
                          },
                        ],
                      }),
                    ApiConstants.publicBookings => _json({
                        'success': true,
                        'data': const [],
                      }),
                    ApiConstants.publicTransactions => _json({
                        'success': true,
                        'data': const [],
                      }),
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

      // 1. Dashboard
      expect(find.byType(AdminShellScreen), findsOneWidget);
      expect(find.byType(AdminDashboardScreen), findsOneWidget);

      // 2. Rooms via BottomNav
      await tester.tap(find.byKey(const Key('bottom_nav_rooms-management')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminRoomsScreen), findsOneWidget);

      // 3. Bookings via BottomNav
      await tester.tap(find.byKey(const Key('bottom_nav_bookings-management')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminBookingsScreen), findsOneWidget);

      // 4. Financial Ledger via BottomNav
      await tester.tap(find.byKey(const Key('bottom_nav_financial-ledger')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminLedgerScreen), findsOneWidget);

      // 5. Staff via Drawer
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('drawer_tab_users-management')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('drawer_tab_users-management')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminStaffScreen), findsOneWidget);

      // 6. Permissions via Drawer
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('drawer_tab_permissions-config')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('drawer_tab_permissions-config')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminPermissionsScreen), findsOneWidget);

      // 7. Saga Monitor is hidden; Audit Logs opens for SysAdmin via Drawer
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('drawer_tab_saga-monitor')), findsNothing);
      await tester.drag(
        find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('drawer_tab_audit-logs')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('drawer_tab_audit-logs')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminAuditLogsScreen), findsOneWidget);

      // Deep-link routes in appRouterProvider resolve to their real screens
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GrandHotelApp)),
      );
      final router = container.read(appRouterProvider);

      router.go(AppRoutes.adminLedger);
      await tester.pumpAndSettle();
      expect(find.byType(AdminLedgerScreen), findsOneWidget);

      router.go(AppRoutes.adminStaff);
      await tester.pumpAndSettle();
      expect(find.byType(AdminStaffScreen), findsOneWidget);

      router.go(AppRoutes.adminPermissions);
      await tester.pumpAndSettle();
      expect(find.byType(AdminPermissionsScreen), findsOneWidget);

      router.go(AppRoutes.adminRooms);
      await tester.pumpAndSettle();
      expect(find.byType(AdminRoomsScreen), findsOneWidget);

      router.go(AppRoutes.adminBookings);
      await tester.pumpAndSettle();
      expect(find.byType(AdminBookingsScreen), findsOneWidget);

      router.go(AppRoutes.adminAuditLogs);
      await tester.pumpAndSettle();
      expect(find.byType(AdminAuditLogsScreen), findsOneWidget);

      router.go(AppRoutes.adminSagas);
      await tester.pumpAndSettle();
      expect(find.byType(AdminSagaMonitorScreen), findsNothing);
      expect(find.byType(AdminAuditLogsScreen), findsOneWidget);

      router.go(AppRoutes.adminDashboard);
      await tester.pumpAndSettle();
      expect(find.byType(AdminDashboardScreen), findsOneWidget);
    });
  });

  group('RolesNotifier protectedSystemRoles', () {
    test('blocks deleting all 7 system roles', () {
      expect(
        RolesNotifier.protectedSystemRoles,
        containsAll([
          'ROLE_SYSADMIN',
          'ROLE_ADMIN',
          'ROLE_MANAGER',
          'ROLE_RECEPTIONIST',
          'ROLE_CASHIER',
          'ROLE_HOUSEKEEPING',
          'ROLE_USER',
        ]),
      );
    });
  });
}
