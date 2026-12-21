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
import 'package:hotel_mobile_app/features/admin/staff/admin_staff_screen.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_form_sheet.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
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

List<Map<String, dynamic>> _buildRoles({bool canManageStaff = true}) => [
      {
        'id': 'ROLE_SYSADMIN',
        'name': 'System Admin',
        'badgeColor': '#D4AF37',
        'permissions': {
          for (final p in PermissionKeys.all) p: true,
        },
      },
      {
        'id': 'ROLE_MANAGER',
        'name': 'Quản Lý',
        'badgeColor': '#8B5CF6',
        'permissions': {
          PermissionKeys.viewStaff: true,
          PermissionKeys.manageStaff: canManageStaff,
        },
      },
      {
        'id': 'ROLE_RECEPTIONIST',
        'name': 'Lễ Tân',
        'badgeColor': '#0284c7',
        'permissions': {
          PermissionKeys.manageBookings: true,
        },
      },
    ];

List<Map<String, dynamic>> _buildStaff() => [
      {
        'id': 'NV-SYS',
        'username': 'sysadmin',
        'name': 'TỔNG GIÁM ĐỐC',
        'fullName': 'TỔNG GIÁM ĐỐC',
        'email': 'sysadmin@grandhotel.vn',
        'phone': '0900000001',
        'roleId': 'ROLE_SYSADMIN',
        'roleName': 'System Admin',
        'roles': ['ROLE_SYSADMIN'],
        'status': 'active',
        'active': true,
      },
      {
        'id': 'NV-REC',
        'username': 'letan.a',
        'name': 'NGUYỄN LỄ TÂN',
        'fullName': 'NGUYỄN LỄ TÂN',
        'email': 'letan@grandhotel.vn',
        'phone': '0900000002',
        'roleId': 'ROLE_RECEPTIONIST',
        'roleName': 'Lễ Tân',
        'roles': ['ROLE_RECEPTIONIST'],
        'status': 'active',
        'active': true,
      },
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AdminStaffScreen & StaffFormSheet', () {
    testWidgets('filters by search/role, protects ROLE_SYSADMIN lock/delete, creates/edits/toggles/deletes staff', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'sys-jwt');
      final prefs = PrefsService();
      final staffDb = _buildStaff();
      final rolesDb = _buildRoles();
      var toggleCalls = 0;
      var deleteCalls = 0;
      Map<String, dynamic>? lastSavedPayload;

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
                      'data': staffDb.first,
                    });
                  }
                  if (options.path == ApiConstants.publicRoles) {
                    return _json({'success': true, 'data': rolesDb});
                  }
                  if (options.path == ApiConstants.publicStaff &&
                      options.method == 'GET') {
                    return _json({'success': true, 'data': staffDb});
                  }
                  if (options.path == ApiConstants.publicStaff &&
                      options.method == 'POST') {
                    lastSavedPayload = Map<String, dynamic>.from(
                      options.data as Map,
                    );
                    final existingId = lastSavedPayload?['id']?.toString();
                    if (existingId != null && existingId.isNotEmpty) {
                      final idx =
                          staffDb.indexWhere((s) => s['id'] == existingId);
                      final updated = {
                        ...staffDb[idx],
                        ...lastSavedPayload!,
                      };
                      staffDb[idx] = updated;
                      return _json({'success': true, 'data': updated});
                    }
                    final created = {
                      ...lastSavedPayload!,
                      'id': 'NV-NEW-1',
                      'lastLogin': 'Chưa đăng nhập',
                    };
                    staffDb.add(created);
                    return _json({'success': true, 'data': created});
                  }
                  if (options.path ==
                          ApiConstants.publicStaffToggleStatus('NV-REC') &&
                      options.method == 'PATCH') {
                    toggleCalls++;
                    final idx = staffDb.indexWhere((s) => s['id'] == 'NV-REC');
                    final wasActive = staffDb[idx]['active'] == true;
                    staffDb[idx] = {
                      ...staffDb[idx],
                      'active': !wasActive,
                      'status': !wasActive ? 'active' : 'locked',
                    };
                    return _json({'success': true, 'data': staffDb[idx]});
                  }
                  if (options.path == ApiConstants.publicStaffById('NV-REC') &&
                      options.method == 'DELETE') {
                    deleteCalls++;
                    staffDb.removeWhere((s) => s['id'] == 'NV-REC');
                    return _json({
                      'success': true,
                      'message': 'Đã xóa nhân viên thành công',
                      'data': null,
                    });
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

      // Open Drawer -> navigate to Quản Trị Viên & Nhân Sự
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      final drawerStaffTab =
          find.byKey(const Key('drawer_tab_users-management'));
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
      await tester.ensureVisible(drawerStaffTab);
      await tester.pumpAndSettle();
      await tester.tap(drawerStaffTab);
      await tester.pumpAndSettle();
      expect(find.byType(AdminStaffScreen), findsOneWidget);

      // Both staff cards shown (scroll NV-REC into view on 600px viewport)
      final verticalListScrollable = find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(find.byKey(const Key('staff_card_NV-SYS')), findsOneWidget);

      // ROLE_SYSADMIN lock and delete buttons are disabled
      final sysToggleBtn = tester.widget<FilledButton>(
        find.byKey(const Key('staff_toggle_btn_NV-SYS')),
      );
      final sysDeleteBtn = tester.widget<IconButton>(
        find.byKey(const Key('staff_delete_btn_NV-SYS')),
      );
      expect(sysToggleBtn.onPressed, isNull);
      expect(sysDeleteBtn.onPressed, isNull);

      await tester.scrollUntilVisible(
        find.byKey(const Key('staff_delete_btn_NV-REC')),
        200,
        scrollable: verticalListScrollable,
      );
      expect(find.byKey(const Key('staff_card_NV-REC')), findsOneWidget);

      // Regular staff buttons are enabled
      final recToggleBtn = tester.widget<FilledButton>(
        find.byKey(const Key('staff_toggle_btn_NV-REC')),
      );
      final recDeleteBtn = tester.widget<IconButton>(
        find.byKey(const Key('staff_delete_btn_NV-REC')),
      );
      expect(recToggleBtn.onPressed, isNotNull);
      expect(recDeleteBtn.onPressed, isNotNull);

      // Guardrail in notifier also rejects SysAdmin toggle/delete
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GrandHotelApp)),
      );
      final sysUser = container.read(staffProvider).staffUsers.first;
      expect(
        await container.read(staffProvider.notifier).toggleStaffStatus(sysUser),
        isNull,
      );
      expect(
        await container.read(staffProvider.notifier).deleteStaff(sysUser),
        isFalse,
      );

      // Scroll all the way back to top so filter bar is clear of AppBar
      await tester.drag(verticalListScrollable, const Offset(0, 500));
      await tester.pumpAndSettle();

      // Filter by role
      final roleFilterChip =
          find.byKey(const Key('staff_role_filter_ROLE_RECEPTIONIST'));
      await tester.ensureVisible(roleFilterChip);
      await tester.tap(roleFilterChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('staff_card_NV-REC')), findsOneWidget);
      expect(find.byKey(const Key('staff_card_NV-SYS')), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('staff_role_filter_ALL')));
      await tester.tap(find.byKey(const Key('staff_role_filter_ALL')));
      await tester.pumpAndSettle();

      // Search filter
      await tester.enterText(
        find.byKey(const Key('staff_search_field')),
        'letan',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('staff_card_NV-REC')), findsOneWidget);
      expect(find.byKey(const Key('staff_card_NV-SYS')), findsNothing);

      await tester.enterText(find.byKey(const Key('staff_search_field')), '');
      await tester.pumpAndSettle();

      // Create new staff via FAB -> StaffFormSheet
      await tester.tap(find.byKey(const Key('admin_staff_add_fab')));
      await tester.pumpAndSettle();
      expect(find.byType(StaffFormSheet), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('staff_form_name_field')),
        'Vũ Hoàng Long',
      );
      await tester.enterText(
        find.byKey(const Key('staff_form_username_field')),
        'long.vu',
      );
      await tester.enterText(
        find.byKey(const Key('staff_form_password_field')),
        'secret123',
      );
      await tester.enterText(
        find.byKey(const Key('staff_form_email_field')),
        'long.vu@grandhotel.vn',
      );
      await tester.enterText(
        find.byKey(const Key('staff_form_phone_field')),
        '0912345678',
      );
      await tester.ensureVisible(find.byKey(const Key('staff_form_submit_btn')));
      await tester.tap(find.byKey(const Key('staff_form_submit_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(lastSavedPayload?['username'], 'long.vu');
      expect(lastSavedPayload?['password'], 'secret123');
      await tester.scrollUntilVisible(
        find.byKey(const Key('staff_card_NV-NEW-1')),
        250,
        scrollable: verticalListScrollable,
      );
      expect(find.byKey(const Key('staff_card_NV-NEW-1')), findsOneWidget);

      // Edit NV-REC without changing password (password omitted from payload)
      await tester.scrollUntilVisible(
        find.byKey(const Key('staff_edit_btn_NV-REC')),
        -250,
        scrollable: verticalListScrollable,
      );
      await tester.drag(verticalListScrollable, const Offset(0, 120));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('staff_edit_btn_NV-REC')));
      await tester.tap(find.byKey(const Key('staff_edit_btn_NV-REC')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('staff_form_name_field')),
        'NGUYỄN LỄ TÂN MỚI',
      );
      await tester.ensureVisible(find.byKey(const Key('staff_form_submit_btn')));
      await tester.tap(find.byKey(const Key('staff_form_submit_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(lastSavedPayload?['id'], 'NV-REC');
      expect(lastSavedPayload?.containsKey('password'), isFalse);
      expect(find.text('NGUYỄN LỄ TÂN MỚI'), findsOneWidget);

      // Toggle lock status on NV-REC
      await tester.ensureVisible(
        find.byKey(const Key('staff_toggle_btn_NV-REC')),
      );
      await tester.tap(find.byKey(const Key('staff_toggle_btn_NV-REC')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_toggle_staff_ok_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(toggleCalls, 1);
      expect(find.text('Mở khóa'), findsOneWidget);

      // Delete NV-REC with confirmation dialog
      await tester.ensureVisible(
        find.byKey(const Key('staff_delete_btn_NV-REC')),
      );
      await tester.tap(find.byKey(const Key('staff_delete_btn_NV-REC')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('staff_delete_dialog_ok_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(deleteCalls, 1);
      expect(find.byKey(const Key('staff_card_NV-REC')), findsNothing);
    });

    testWidgets('hides add FAB and action buttons when user lacks manage_staff permission', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'mgr-jwt');
      final prefs = PrefsService();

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
                        'id': 'NV-MGR',
                        'username': 'manager',
                        'fullName': 'QUẢN LÝ CA',
                        'roleId': 'ROLE_MANAGER',
                        'roles': ['ROLE_MANAGER'],
                      },
                    });
                  }
                  if (options.path == ApiConstants.publicRoles) {
                    return _json({
                      'success': true,
                      'data': _buildRoles(canManageStaff: false),
                    });
                  }
                  if (options.path == ApiConstants.publicStaff) {
                    return _json({'success': true, 'data': _buildStaff()});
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

      // Manager only has view_staff -> auto-lands on AdminStaffScreen
      expect(find.byType(AdminStaffScreen), findsOneWidget);
      final verticalListScrollable = find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('staff_card_NV-REC')),
        200,
        scrollable: verticalListScrollable,
      );
      expect(find.byKey(const Key('staff_card_NV-REC')), findsOneWidget);
      expect(find.byKey(const Key('admin_staff_add_fab')), findsNothing);
      expect(find.byKey(const Key('staff_edit_btn_NV-REC')), findsNothing);
      expect(find.byKey(const Key('staff_toggle_btn_NV-REC')), findsNothing);
      expect(find.byKey(const Key('staff_delete_btn_NV-REC')), findsNothing);
    });
  });
}
