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
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/utils/image_base64_helper.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_shell_screen.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSecureStorage extends SecureStorageService {
  _FakeSecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async {
    this.token = token.trim().isEmpty ? null : token.trim();
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async {
    token = null;
  }

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> clearAll() async {
    token = null;
  }
}

class _FakeImageBase64Helper extends ImageBase64Helper {
  static const String sampleDataUri =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

  @override
  Future<String?> pickAndEncodeToBase64({
    required ImageSource source,
    int maxBytes = ImageBase64Helper.maxBytesDefault,
    int initialQuality = 85,
    int maxWidth = 1600,
    int maxHeight = 1600,
  }) async {
    return sampleDataUri;
  }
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

class _NoOpSseClient extends SseClient {
  _NoOpSseClient() : super(url: 'http://fake.local/stream');

  @override
  void connect({
    required String? token,
    required void Function(Map<String, dynamic> eventJson) onEvent,
    void Function()? onOpen,
    void Function(Object error)? onError,
    void Function()? onUnauthorized,
  }) {}

  @override
  void disconnect() {}

  @override
  void dispose() {}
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

ProviderScope _buildTestApp({
  required _FakeSecureStorage storage,
  required Future<ResponseBody> Function(
    RequestOptions options,
    Map<String, dynamic>? body,
  ) onRequest,
  ImageBase64Helper? imageHelper,
}) {
  final prefs = PrefsService();
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      secureStorageServiceProvider.overrideWithValue(storage),
      prefsServiceProvider.overrideWithValue(prefs),
      sseClientFactoryProvider.overrideWithValue(() => _NoOpSseClient()),
      if (imageHelper != null)
        imageBase64HelperProvider.overrideWithValue(imageHelper),
      dioClientProvider.overrideWith((ref) {
        return DioClient(
          secureStorage: storage,
          onUnauthorized: () =>
              ref.read(authProvider.notifier).handleSessionExpired(),
          httpClientAdapter: _StubAdapter((options, body) async {
            if (options.path == ApiConstants.publicRooms ||
                options.path == ApiConstants.publicBookings ||
                options.path == ApiConstants.publicTransactions ||
                options.path == ApiConstants.publicRoles ||
                options.path == ApiConstants.publicStaff) {
              return _json({'success': true, 'data': const []});
            }
            return onRequest(options, body);
          }),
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

  group('GoRouter & Shell navigation', () {
    testWidgets('boots from Splash to Guest Customer Shell with 3 tabs', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage();
      await tester.pumpWidget(
        _buildTestApp(
          storage: storage,
          onRequest: (options, body) async => _json({'success': true, 'data': {}}),
        ),
      );

      // Initial frame shows Splash screen
      expect(find.text('Đang khởi tạo phiên làm việc...'), findsOneWidget);

      await tester.pumpAndSettle();

      // Transitions to Customer Shell Explore tab for Guests
      expect(find.text('Khám phá'), findsOneWidget);
      expect(find.text('Đơn của tôi'), findsOneWidget);
      expect(find.text('Tài khoản'), findsOneWidget);
      expect(find.text('Trải Nghiệm Kỳ Nghỉ 5 Sao'), findsOneWidget);

      await tester.tap(find.text('Đơn của tôi'));
      await tester.pumpAndSettle();
      expect(find.text('Đăng Nhập Để Xem Đơn'), findsOneWidget);

      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Thành Viên Grand Hotel'), findsOneWidget);
    });

    testWidgets('/admin blocks Guest and Customer, allows Admin and switching shells', (
      WidgetTester tester,
    ) async {
      // 1. Guest blocked from /admin -> redirected to /login
      final guestStorage = _FakeSecureStorage();
      await tester.pumpWidget(
        _buildTestApp(
          storage: guestStorage,
          onRequest: (options, body) async => _json({'success': true, 'data': {}}),
        ),
      );
      await tester.pumpAndSettle();

      final guestCtx = tester.element(find.text('Trải Nghiệm Kỳ Nghỉ 5 Sao'));
      ProviderScope.containerOf(guestCtx).read(appRouterProvider).go(AppRoutes.admin);
      await tester.pumpAndSettle();
      expect(find.text('Đăng Nhập Hệ Thống'), findsOneWidget);

      // 2. Customer (ROLE_USER) blocked from /admin -> redirected to /explore
      final customerStorage = _FakeSecureStorage(token: 'cust-jwt');
      await tester.pumpWidget(
        _buildTestApp(
          storage: customerStorage,
          onRequest: (options, body) async {
            return _json({
              'success': true,
              'data': {
                'id': 'U-1',
                'username': 'cust@example.com',
                'fullName': 'KHÁCH HÀNG',
                'roleId': 'ROLE_USER',
                'roles': ['ROLE_USER'],
                'effectivePermissions': {},
              },
            });
          },
        ),
      );
      await tester.pumpAndSettle();

      final custCtx = tester.element(find.text('Xin chào, KHÁCH HÀNG'));
      ProviderScope.containerOf(custCtx).read(appRouterProvider).go(AppRoutes.admin);
      await tester.pumpAndSettle();
      expect(find.text('Xin chào, KHÁCH HÀNG'), findsOneWidget);
      expect(find.byType(AdminShellScreen), findsNothing);

      // 3. Admin allowed on /admin and can switch between Admin Shell and Customer Shell
      final adminStorage = _FakeSecureStorage(token: 'admin-jwt');
      await tester.pumpWidget(
        _buildTestApp(
          storage: adminStorage,
          onRequest: (options, body) async {
            return _json({
              'success': true,
              'data': {
                'id': 'NV-1',
                'username': 'admin',
                'fullName': 'QUẢN TRỊ VIÊN',
                'roleId': 'ROLE_ADMIN',
                'roleName': 'Quản Trị Viên',
                'roles': ['ROLE_ADMIN'],
                'effectivePermissions': {'VIEW_KPI': true, 'MANAGE_ROOMS': true},
              },
            });
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AdminShellScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('admin_switch_customer_btn')));
      await tester.tap(find.byKey(const Key('admin_switch_customer_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Xin chào, QUẢN TRỊ VIÊN'), findsOneWidget);

      await tester.tap(find.byKey(const Key('explore_admin_switch_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminShellScreen), findsOneWidget);
    });

    testWidgets('shows returning welcome greeting on ExploreHomeScreen when returningLogin is true', (
      WidgetTester tester,
    ) async {
      final returningStorage = _FakeSecureStorage(token: 'returning-jwt');
      await tester.pumpWidget(
        _buildTestApp(
          storage: returningStorage,
          onRequest: (options, body) async {
            return _json({
              'success': true,
              'data': {
                'id': 'U-RET',
                'username': 'returning@example.com',
                'fullName': 'KHÁCH QUEN',
                'roleId': 'ROLE_USER',
                'roles': ['ROLE_USER'],
                'loginCount': 2,
                'returningLogin': true,
                'effectivePermissions': {},
              },
            });
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chào mừng trở lại, KHÁCH QUEN'), findsOneWidget);
    });
  });

  group('LoginScreen', () {
    testWidgets('toggles password visibility, shows 429 banner, supports Guest & Admin login', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage();
      var returnRateLimit = true;

      await tester.pumpWidget(
        _buildTestApp(
          storage: storage,
          onRequest: (options, body) async {
            if (options.path == ApiConstants.authLogin) {
              if (returnRateLimit) {
                return _json(
                  {'success': false, 'message': 'Quá nhiều yêu cầu (tối đa 15 yêu cầu/phút).'},
                  statusCode: 429,
                );
              }
              return _json({
                'success': true,
                'data': {
                  'token': 'admin-jwt-999',
                  'id': 'NV-2',
                  'username': 'reception',
                  'fullName': 'LỄ TÂN TRƯỞNG',
                  'roleId': 'ROLE_RECEPTIONIST',
                  'roleName': 'Lễ Tân',
                  'roles': ['ROLE_RECEPTIONIST'],
                  'effectivePermissions': {'MANAGE_BOOKINGS': true},
                },
              });
            }
            return _json({'success': true, 'data': {}});
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('explore_login_btn')));
      await tester.pumpAndSettle();

      // Check obscureText toggle
      final pwdEditableBefore = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('login_password_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(pwdEditableBefore.obscureText, isTrue);

      await tester.tap(find.byKey(const Key('login_toggle_password_btn')));
      await tester.pump();
      final pwdEditableAfter = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('login_password_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(pwdEditableAfter.obscureText, isFalse);

      // Submit & verify 429 error banner
      await tester.enterText(
        find.byKey(const Key('login_username_field')),
        'reception@grandhotel.vn',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        '123456',
      );
      await tester.ensureVisible(find.byKey(const Key('login_submit_btn')));
      await tester.tap(find.byKey(const Key('login_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Quá nhiều yêu cầu (429)'), findsOneWidget);

      // Guest browse button navigates to Explore
      await tester.ensureVisible(find.byKey(const Key('login_guest_browse_btn')));
      await tester.tap(find.byKey(const Key('login_guest_browse_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Trải Nghiệm Kỳ Nghỉ 5 Sao'), findsOneWidget);

      // Return to login and succeed as Staff -> navigates to /admin
      returnRateLimit = false;
      await tester.tap(find.byKey(const Key('explore_login_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('login_username_field')),
        'reception@grandhotel.vn',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        '123456',
      );
      await tester.ensureVisible(find.byKey(const Key('login_submit_btn')));
      await tester.tap(find.byKey(const Key('login_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(AdminShellScreen), findsOneWidget);
    });
  });

  group('RegisterScreen', () {
    testWidgets('completes 3-step registration with uppercase name, DatePicker, and CCCD image upload', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage();
      Map<String, dynamic>? submittedPayload;

      await tester.pumpWidget(
        _buildTestApp(
          storage: storage,
          imageHelper: _FakeImageBase64Helper(),
          onRequest: (options, body) async {
            if (options.path == ApiConstants.authRegister) {
              submittedPayload = body;
              return _json({
                'success': true,
                'data': {
                  'token': 'reg-jwt-111',
                  'id': 'U-50',
                  'username': 'minh.tran@email.com',
                  'fullName': body?['fullName'] ?? 'TRẦN MINH',
                  'name': body?['fullName'] ?? 'TRẦN MINH',
                  'email': 'minh.tran@email.com',
                  'phone': body?['phone'],
                  'cccd': body?['cccd'],
                  'cccdFront': body?['cccdFront'],
                  'roleId': 'ROLE_USER',
                  'roles': ['ROLE_USER'],
                },
              });
            }
            return _json({'success': true, 'data': {}});
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account_guest_register_btn')));
      await tester.pumpAndSettle();

      // Personal info validation check
      await tester.ensureVisible(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.tap(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập họ và tên đầy đủ.'), findsOneWidget);

      // Fill personal info fields
      await tester.enterText(find.byKey(const Key('reg_fullname_field')), 'trần minh');
      await tester.enterText(find.byKey(const Key('reg_phone_field')), '0909888777');
      await tester.enterText(find.byKey(const Key('reg_email_field')), 'minh.tran@email.com');

      await tester.tap(find.byKey(const Key('reg_dob_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('reg_address_field')));
      await tester.enterText(find.byKey(const Key('reg_address_field')), 'Quận 1, TP.HCM');

      await tester.ensureVisible(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.tap(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.pumpAndSettle();

      // CCCD number, issue date, and photo upload
      expect(find.text('Bước 2: Định danh CCCD / Hộ chiếu'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('reg_cccd_field')), '079095009999');

      await tester.tap(find.byKey(const Key('reg_cccd_date_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('reg_cccd_front_picker')));
      await tester.tap(find.byKey(const Key('reg_cccd_front_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn từ Thư viện ảnh'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.tap(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.pumpAndSettle();

      // Password validation and submission
      expect(find.text('TRẦN MINH'), findsOneWidget);
      expect(find.text('Đã tải 1 mặt'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('reg_password_field')), '123');
      await tester.enterText(find.byKey(const Key('reg_confirm_password_field')), '123456');
      await tester.ensureVisible(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.tap(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Mật khẩu phải có ít nhất 6 ký tự.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('reg_password_field')), 'secret123');
      await tester.enterText(find.byKey(const Key('reg_confirm_password_field')), 'secret123');
      await tester.ensureVisible(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.tap(find.byKey(const Key('register_next_or_submit_btn')));
      await tester.pumpAndSettle();

      expect(submittedPayload?['fullName'], 'TRẦN MINH');
      expect(submittedPayload?['cccd'], '079095009999');
      expect(submittedPayload?['cccdFront'], _FakeImageBase64Helper.sampleDataUri);
      expect(find.text('Xin chào, TRẦN MINH'), findsOneWidget);
    });
  });

  group('ProfileScreen', () {
    testWidgets('shows CCCD verification badges, updates profile, and logs out to Explore', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'user-jwt');
      var currentCccd = '';

      await tester.pumpWidget(
        _buildTestApp(
          storage: storage,
          onRequest: (options, body) async {
            if (options.path == ApiConstants.authMe) {
              return _json({
                'success': true,
                'data': {
                  'id': 'U-20',
                  'username': 'user20@email.com',
                  'fullName': 'PHẠM LAN',
                  'name': 'PHẠM LAN',
                  'email': 'user20@email.com',
                  'phone': '0901112223',
                  'cccd': currentCccd,
                  'roleId': 'ROLE_USER',
                  'roleName': 'Khách Hàng',
                  'roles': ['ROLE_USER'],
                },
              });
            }
            if (options.path == ApiConstants.authProfile) {
              currentCccd = body?['cccd']?.toString() ?? '';
              return _json({
                'success': true,
                'data': {
                  'id': 'U-20',
                  'username': 'user20@email.com',
                  'fullName': body?['fullName'] ?? 'PHẠM LAN',
                  'name': body?['name'] ?? 'PHẠM LAN',
                  'email': 'user20@email.com',
                  'phone': body?['phone'] ?? '0901112223',
                  'cccd': currentCccd,
                  'roleId': 'ROLE_USER',
                  'roleName': 'Khách Hàng',
                  'roles': ['ROLE_USER'],
                },
              });
            }
            return _json({'success': true, 'data': {}});
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tài khoản'));
      await tester.pumpAndSettle();

      // Initially no CCCD -> badge 'Chưa cập nhật CCCD', no admin button
      expect(find.text('Chưa cập nhật CCCD'), findsOneWidget);
      expect(find.byKey(const Key('profile_enter_admin_btn')), findsNothing);

      // Update CCCD and save
      await tester.ensureVisible(find.byKey(const Key('profile_cccd_field')));
      await tester.enterText(find.byKey(const Key('profile_cccd_field')), '079200001234');
      await tester.ensureVisible(find.byKey(const Key('profile_save_btn')));
      await tester.tap(find.byKey(const Key('profile_save_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Đã khai báo số (thiếu ảnh)'), findsOneWidget);

      // Wait for the floating save toast SnackBar to auto-dismiss before tapping bottom Logout button
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Logout -> confirmation dialog -> back to Explore as Guest
      await tester.ensureVisible(find.byKey(const Key('profile_logout_btn')));
      await tester.tap(find.byKey(const Key('profile_logout_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng xuất'));
      await tester.pumpAndSettle();

      expect(find.text('Trải Nghiệm Kỳ Nghỉ 5 Sao'), findsOneWidget);
      expect(await storage.readToken(), isNull);
    });

    testWidgets('shows "Vào Trang Quản Trị" button for Staff/Admin and navigates to /admin', (
      WidgetTester tester,
    ) async {
      final storage = _FakeSecureStorage(token: 'staff-jwt');

      await tester.pumpWidget(
        _buildTestApp(
          storage: storage,
          onRequest: (options, body) async {
            return _json({
              'success': true,
              'data': {
                'id': 'NV-5',
                'username': 'cashier',
                'fullName': 'THU NGÂN VIP',
                'name': 'THU NGÂN VIP',
                'cccd': '079090001111',
                'roleId': 'ROLE_CASHIER',
                'roleName': 'Thu Ngân',
                'roles': ['ROLE_CASHIER'],
                'effectivePermissions': {'MANAGE_FINANCES': true},
              },
            });
          },
        ),
      );
      await tester.pumpAndSettle();

      // Open Profile via Admin Drawer button
      await tester.tap(find.byKey(const Key('admin_drawer_btn')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('admin_open_profile_btn')));
      await tester.tap(find.byKey(const Key('admin_open_profile_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Đã khai báo số (thiếu ảnh)'), findsOneWidget);
      expect(find.byKey(const Key('profile_enter_admin_btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile_enter_admin_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminShellScreen), findsOneWidget);
    });
  });
}
