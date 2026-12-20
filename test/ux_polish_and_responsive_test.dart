import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/features/admin/bookings/admin_bookings_screen.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/admin_dashboard_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/admin_ledger_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/permissions/admin_permissions_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/rooms/admin_rooms_screen.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_shell_screen.dart';
import 'package:hotel_mobile_app/features/admin/shell/notifications_sheet.dart';
import 'package:hotel_mobile_app/features/admin/staff/admin_staff_screen.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/screens/login_screen.dart';
import 'package:hotel_mobile_app/features/auth/screens/register_screen.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/screens/my_bookings_screen.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/screens/explore_home_screen.dart';
import 'package:hotel_mobile_app/features/rooms/screens/room_detail_screen.dart';
import 'package:hotel_mobile_app/features/shell/splash_screen.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class _TrackingSecureStorage extends SecureStorageService {
  _TrackingSecureStorage({this.token});

  String? token;
  int deleteCalls = 0;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async {
    deleteCalls++;
    token = null;
  }

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> clearAll() async => token = null;
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.onSend);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) onSend;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) => onSend(request);
}

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(this._initial);

  final AuthState _initial;

  @override
  AuthState build() => _initial;

  @override
  Future<void> initialize({bool force = false}) async {}
}

class _StubAdminContextNotifier extends AdminContextNotifier {
  _StubAdminContextNotifier(this._initial);

  final AdminContextState _initial;

  @override
  AdminContextState build() => _initial;

  @override
  Future<void> loadStaffAndRoles({bool force = false}) async {}
}

class _StubRoomsNotifier extends RoomsNotifier {
  _StubRoomsNotifier(this._initial, {this.onLoad});

  final RoomsState _initial;
  final VoidCallback? onLoad;

  @override
  RoomsState build() => _initial;

  @override
  Future<void> loadRooms({bool force = false}) async {
    if (force) onLoad?.call();
  }

  @override
  Future<void> refresh({bool suppressError = false}) async => onLoad?.call();
}

class _StubBookingsNotifier extends BookingsNotifier {
  _StubBookingsNotifier(this._initial, {this.onLoad});

  final BookingsState _initial;
  final VoidCallback? onLoad;

  @override
  BookingsState build() => _initial;

  @override
  Future<void> loadBookings({bool force = false}) async {
    if (force) onLoad?.call();
  }

  @override
  Future<void> refresh({bool suppressError = false}) async => onLoad?.call();
}

class _StubTransactionsNotifier extends TransactionsNotifier {
  _StubTransactionsNotifier(this._initial, {this.onLoad});

  final TransactionsState _initial;
  final VoidCallback? onLoad;

  @override
  TransactionsState build() => _initial;

  @override
  Future<void> loadTransactions({bool force = false}) async {
    if (force) onLoad?.call();
  }

  @override
  Future<void> refresh({bool suppressError = false}) async => onLoad?.call();
}

class _StubStaffNotifier extends StaffNotifier {
  _StubStaffNotifier(this._initial, {this.onLoad});

  final StaffState _initial;
  final VoidCallback? onLoad;

  @override
  StaffState build() => _initial;

  @override
  Future<void> loadStaff({bool force = false}) async {
    if (force) onLoad?.call();
  }
}

class _StubRolesNotifier extends RolesNotifier {
  _StubRolesNotifier(this._initial, {this.onLoad});

  final RolesState _initial;
  final VoidCallback? onLoad;

  @override
  RolesState build() => _initial;

  @override
  Future<void> loadRoles({bool force = false}) async {
    if (force) onLoad?.call();
  }
}

class _StubAdminNotificationsNotifier extends AdminNotificationsNotifier {
  _StubAdminNotificationsNotifier(this._initial, {this.onManualSync});

  final AdminNotificationsState _initial;
  final VoidCallback? onManualSync;

  @override
  AdminNotificationsState build() => _initial;

  @override
  Future<void> start({bool observeLifecycle = true}) async {}

  @override
  void stop({bool disposeSse = false, bool updateState = true}) {}

  @override
  Future<void> manualSync() async {
    onManualSync?.call();
  }
}

final _sampleSysAdmin = UserModel(
  id: 'NV-SYS',
  username: 'sysadmin',
  fullName: 'Quản Trị Cấp Cao Hoàng Gia',
  name: 'Quản Trị Cấp Cao Hoàng Gia',
  email: 'sysadmin@grandhotel.vn',
  phone: '0901234567',
  roleId: 'ROLE_SYSADMIN',
  roleName: 'Quản Trị Viên Hệ Thống (SysAdmin)',
  roles: const ['ROLE_SYSADMIN'],
  effectivePermissions: {for (final key in PermissionKeys.all) key: true},
  token: 'test-jwt',
);

final _sampleSimulatedStaff = UserModel(
  id: 'NV-202',
  username: 'letan_longname',
  fullName: 'Nguyễn Trần Bảo Ngọc Linh Chi',
  name: 'Nguyễn Trần Bảo Ngọc Linh Chi',
  email: 'bao.ngoc.linh.chi@grandhotel.vn',
  phone: '0909888777',
  roleId: 'ROLE_RECEPTIONIST',
  roleName: 'Nhân Viên Lễ Tân Ca Đêm Cao Cấp',
  roles: const ['ROLE_RECEPTIONIST'],
  lastLogin: '01/12/2026 21:30',
);

final _sampleRoles = [
  RoleModel(
    id: 'ROLE_SYSADMIN',
    name: 'Quản Trị Viên Hệ Thống (SysAdmin)',
    badgeColor: '#b91c1c',
    description: 'Toàn quyền quản trị hệ thống và cấu hình phân quyền RBAC.',
    permissions: {for (final key in PermissionKeys.all) key: true},
  ),
  const RoleModel(
    id: 'ROLE_RECEPTIONIST',
    name: 'Nhân Viên Lễ Tân Ca Đêm Cao Cấp',
    badgeColor: '#2563eb',
    description: 'Quản lý đặt phòng, check-in, check-out và thu tiền trực tiếp.',
    permissions: {
      PermissionKeys.viewKpi: true,
      PermissionKeys.viewRevenue: true,
      PermissionKeys.manageRooms: true,
      PermissionKeys.roomCheckinCheckout: true,
      PermissionKeys.roomCleaning: true,
      PermissionKeys.manageBookings: true,
      PermissionKeys.createBooking: true,
      PermissionKeys.cancelBooking: true,
      PermissionKeys.manageFinances: true,
      PermissionKeys.viewStaff: true,
      PermissionKeys.manageStaff: true,
      PermissionKeys.configPermissions: true,
    },
  ),
];

final _sampleRooms = [
  const RoomModel(
    id: '101',
    name: 'Presidential Ocean Panorama Suite Hoàng Gia',
    type: 'Suite',
    price: 4500000,
    status: RoomStatus.available,
    beds: '1 Giường King Hoàng Gia',
    view: 'Hướng Vịnh Biển 270°',
    size: '68m²',
    maxGuests: 3,
  ),
  const RoomModel(
    id: '202',
    name: 'Superior Garden Balcony',
    type: 'Superior',
    price: 1650000,
    status: RoomStatus.occupied,
    currentGuest: 'NGUYỄN HOÀNG MINH KHANG',
    maxGuests: 2,
  ),
];

final _sampleBookings = [
  BookingModel(
    id: 'BK-20261201-9988',
    userId: 'NV-SYS',
    username: 'sysadmin',
    customerName: 'Nguyễn Trần Bảo Ngọc Linh Chi',
    phone: '0909888777',
    cccd: '079198001234',
    roomId: '101',
    roomName: 'Presidential Ocean Panorama Suite Hoàng Gia',
    checkIn: '2026-12-01',
    checkOut: '2026-12-04',
    nights: 3,
    totalAmount: 13500000,
    depositAmount: 6750000,
    paidAmount: 0,
    remainingAmount: 13500000,
    status: BookingStatus.pendingCheckIn,
    createdAt: '2026-12-01',
  ),
];

final _sampleTransactions = [
  const TransactionModel(
    id: 'TX-20261201-8899',
    bookingId: 'BK-20261201-9988',
    customerName: 'Nguyễn Trần Bảo Ngọc Linh Chi',
    type: 'Đặt cọc giữ phòng 50% VietQR',
    method: PaymentMethod.vietQr,
    amount: 6750000,
    date: '01/12/2026 21:45',
    year: 2026,
    month: 12,
    staff: 'Cổng Online VietQR',
    status: TransactionStatus.pendingConfirmation,
  ),
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiException Vietnamese Localization', () {
    DioException makeBadResponse(int statusCode, Object? data) {
      final req = RequestOptions(path: '/auth/login');
      return DioException(
        requestOptions: req,
        response:
            Response(requestOptions: req, statusCode: statusCode, data: data),
        type: DioExceptionType.badResponse,
      );
    }

    test('translates English Spring Security messages & preserves Vietnamese',
        () {
      expect(
        ApiException.fromDioException(
          makeBadResponse(401, {'success': false, 'message': 'Bad credentials'}),
        ).message,
        'Tài khoản hoặc mật khẩu không chính xác.',
      );

      expect(
        ApiException.fromDioException(
          makeBadResponse(401, {'success': false, 'message': 'User is disabled'}),
        ).message,
        'Tài khoản của bạn đã bị khóa hoặc vô hiệu hóa.',
      );

      expect(
        ApiException.fromDioException(
          makeBadResponse(403, {'success': false, 'message': 'Access Denied'}),
        ).message,
        'Từ chối truy cập: Bạn không có đủ thẩm quyền thực hiện thao tác này.',
      );

      // Vietnamese message from GlobalExceptionHandler must pass through verbatim
      const vnBadRequest = 'Phòng này hiện không còn trống để đặt.';
      expect(
        ApiException.fromDioException(
          makeBadResponse(400, {'success': false, 'message': vnBadRequest}),
        ).message,
        vnBadRequest,
      );

      const vn401 =
          'Bạn chưa đăng nhập hoặc token đã hết hạn / không hợp lệ.';
      expect(
        ApiException.fromDioException(
          makeBadResponse(401, {'success': false, 'message': vn401}),
        ).message,
        vn401,
      );
    });

    test('handles SocketException / HttpException / unknown without English leak',
        () {
      final socketEx = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/rooms'),
          type: DioExceptionType.unknown,
          error: const SocketException('Failed host lookup: 103.82.26.60'),
        ),
      );
      expect(socketEx.isNetworkError, isTrue);
      expect(
        socketEx.message,
        'Không có kết nối mạng hoặc không thể kết nối tới máy chủ.',
      );

      final httpEx = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/rooms'),
          type: DioExceptionType.unknown,
          error: const HttpException('Connection closed before full header'),
        ),
      );
      expect(httpEx.isNetworkError, isTrue);

      final unknownEx = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/rooms'),
          type: DioExceptionType.unknown,
          message: 'XMLHttpRequest error on some internal channel',
        ),
      );
      expect(unknownEx.type, ApiErrorType.unknown);
      expect(
        unknownEx.message,
        'Đã xảy ra lỗi kết nối không xác định. Vui lòng thử lại.',
      );
    });
  });

  group('401 Session Expiry & SSE 401 Termination', () {
    test('concurrent handleSessionExpired calls deduplicate token cleanup',
        () async {
      final storage = _TrackingSecureStorage(token: 'expired-jwt');
      final prefs = PrefsService();
      await prefs.saveCachedUser(_sampleSysAdmin);

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      await Future.wait([
        notifier.handleSessionExpired(),
        notifier.handleSessionExpired(),
        notifier.handleSessionExpired(),
      ]);

      expect(storage.deleteCalls, 1);
      expect(container.read(authProvider).isGuest, isTrue);
      expect(container.read(authProvider).sessionExpiredCount, 1);
      expect(
        container.read(authProvider).errorMessage,
        'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      );
      expect(await prefs.readCachedUser(), isNull);
    });

    test('SseClient receiving HTTP 401 invokes onUnauthorized and does not reconnect',
        () async {
      var attempts = 0;
      var unauthorizedCalls = 0;
      final errors = <Object>[];

      final sse = SseClient(
        url: 'http://example.test/api/public/notifications/stream',
        reconnectDelay: const Duration(milliseconds: 20),
        clientFactory: () => _FakeHttpClient((_) async {
          attempts++;
          return http.StreamedResponse(Stream<List<int>>.empty(), 401);
        }),
      );
      addTearDown(sse.dispose);

      sse.connect(
        token: 'expired-jwt',
        onEvent: (_) {},
        onError: errors.add,
        onUnauthorized: () => unauthorizedCalls++,
      );

      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(attempts, 1);
      expect(unauthorizedCalls, 1);
      expect(errors.length, 1);
      expect(sse.isConnected, isFalse);
    });
  });

  group('GrandHotelApp & Admin Screens Loading / Error / Empty / Refresh UX',
      () {
    testWidgets('GrandHotelApp title is "Grand Hotel"', (tester) async {
      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider
              .overrideWithValue(_TrackingSecureStorage()),
          prefsServiceProvider.overrideWithValue(PrefsService()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const GrandHotelApp(),
        ),
      );
      final appWidget =
          tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(appWidget.title, 'Grand Hotel');
      await tester.pumpAndSettle();
    });

    testWidgets(
      'AdminRoomsScreen & AdminBookingsScreen show Shimmer loading, ErrorRetryCard with retry callback, and RefreshIndicator',
      (tester) async {
        var roomsRetryCount = 0;
        var bookingsRetryCount = 0;

        final adminCtxState = AdminContextState(
          currentUser: _sampleSysAdmin,
          activeStaffId: _sampleSysAdmin.id,
          rolesConfig: _sampleRoles,
          hasLoadedMeta: true,
        );

        // 1. AdminRoomsScreen Shimmer loading
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  AuthState(
                    status: AuthStatus.authenticated,
                    user: _sampleSysAdmin,
                  ),
                ),
              ),
              adminContextProvider.overrideWith(
                () => _StubAdminContextNotifier(adminCtxState),
              ),
              adminNotificationsProvider.overrideWith(
                () => _StubAdminNotificationsNotifier(
                  const AdminNotificationsState(),
                ),
              ),
              roomsProvider.overrideWith(
                () => _StubRoomsNotifier(
                  RoomsState(
                    isLoading: true,
                    hasLoaded: false,
                    filter: RoomsFilter.initial(),
                  ),
                ),
              ),
              bookingsProvider.overrideWith(
                () => _StubBookingsNotifier(const BookingsState()),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminRoomsScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_rooms_shimmer')), findsOneWidget);
        expect(find.byType(RefreshIndicator), findsOneWidget);

        // 2. AdminRoomsScreen ErrorRetryCard + Retry button
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  AuthState(
                    status: AuthStatus.authenticated,
                    user: _sampleSysAdmin,
                  ),
                ),
              ),
              adminContextProvider.overrideWith(
                () => _StubAdminContextNotifier(adminCtxState),
              ),
              adminNotificationsProvider.overrideWith(
                () => _StubAdminNotificationsNotifier(
                  const AdminNotificationsState(),
                ),
              ),
              roomsProvider.overrideWith(
                () => _StubRoomsNotifier(
                  RoomsState(
                    hasLoaded: false,
                    errorMessage: 'Không có kết nối mạng.',
                    filter: RoomsFilter.initial(),
                  ),
                  onLoad: () => roomsRetryCount++,
                ),
              ),
              bookingsProvider.overrideWith(
                () => _StubBookingsNotifier(const BookingsState()),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminRoomsScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_rooms_error')), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin_rooms_retry_btn')));
        await tester.pump();
        expect(roomsRetryCount, 1);

        // 3. AdminBookingsScreen Shimmer loading
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  AuthState(
                    status: AuthStatus.authenticated,
                    user: _sampleSysAdmin,
                  ),
                ),
              ),
              adminContextProvider.overrideWith(
                () => _StubAdminContextNotifier(adminCtxState),
              ),
              adminNotificationsProvider.overrideWith(
                () => _StubAdminNotificationsNotifier(
                  const AdminNotificationsState(),
                ),
              ),
              roomsProvider.overrideWith(
                () => _StubRoomsNotifier(
                  RoomsState(filter: RoomsFilter.initial()),
                ),
              ),
              bookingsProvider.overrideWith(
                () => _StubBookingsNotifier(
                  const BookingsState(isLoading: true, hasLoaded: false),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminBookingsScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_bookings_shimmer')), findsOneWidget);

        // 4. AdminBookingsScreen ErrorRetryCard + Retry button
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(
                  AuthState(
                    status: AuthStatus.authenticated,
                    user: _sampleSysAdmin,
                  ),
                ),
              ),
              adminContextProvider.overrideWith(
                () => _StubAdminContextNotifier(adminCtxState),
              ),
              adminNotificationsProvider.overrideWith(
                () => _StubAdminNotificationsNotifier(
                  const AdminNotificationsState(),
                ),
              ),
              roomsProvider.overrideWith(
                () => _StubRoomsNotifier(
                  RoomsState(filter: RoomsFilter.initial()),
                ),
              ),
              bookingsProvider.overrideWith(
                () => _StubBookingsNotifier(
                  const BookingsState(
                    errorMessage: 'Kết nối máy chủ quá thời gian chờ.',
                  ),
                  onLoad: () => bookingsRetryCount++,
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminBookingsScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_bookings_error')), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin_bookings_retry_btn')));
        await tester.pump();
        expect(bookingsRetryCount, 1);
      },
    );

    testWidgets(
      'AdminLedgerScreen, AdminStaffScreen, AdminPermissionsScreen & AdminDashboardScreen show Shimmer and ErrorRetryCard',
      (tester) async {
        var txRetry = 0;
        var staffRetry = 0;
        var rolesRetry = 0;
        var dashboardRetry = 0;

        final adminCtxState = AdminContextState(
          currentUser: _sampleSysAdmin,
          activeStaffId: _sampleSysAdmin.id,
          rolesConfig: _sampleRoles,
          hasLoadedMeta: true,
        );

        List<dynamic> baseOverrides({
          bool txLoading = false,
          String? txError,
          bool staffLoading = false,
          String? staffError,
          bool rolesLoading = false,
          String? rolesError,
          bool roomsLoading = false,
          String? roomsError,
          bool emptyAdminRoles = false,
        }) {
          return [
            authProvider.overrideWith(
              () => _StubAuthNotifier(
                AuthState(
                  status: AuthStatus.authenticated,
                  user: _sampleSysAdmin,
                ),
              ),
            ),
            adminContextProvider.overrideWith(
              () => _StubAdminContextNotifier(
                emptyAdminRoles
                    ? adminCtxState.copyWith(rolesConfig: const [])
                    : adminCtxState,
              ),
            ),
            adminNotificationsProvider.overrideWith(
              () => _StubAdminNotificationsNotifier(
                const AdminNotificationsState(),
                onManualSync: () => dashboardRetry++,
              ),
            ),
            roomsProvider.overrideWith(
              () => _StubRoomsNotifier(
                RoomsState(
                  isLoading: roomsLoading,
                  errorMessage: roomsError,
                  filter: RoomsFilter.initial(),
                ),
              ),
            ),
            bookingsProvider.overrideWith(
              () => _StubBookingsNotifier(const BookingsState()),
            ),
            transactionsProvider.overrideWith(
              () => _StubTransactionsNotifier(
                TransactionsState(
                  isLoading: txLoading,
                  errorMessage: txError,
                ),
                onLoad: () => txRetry++,
              ),
            ),
            staffProvider.overrideWith(
              () => _StubStaffNotifier(
                StaffState(
                  isLoading: staffLoading,
                  errorMessage: staffError,
                ),
                onLoad: () => staffRetry++,
              ),
            ),
            rolesProvider.overrideWith(
              () => _StubRolesNotifier(
                RolesState(
                  isLoading: rolesLoading,
                  errorMessage: rolesError,
                ),
                onLoad: () => rolesRetry++,
              ),
            ),
          ];
        }

        // Ledger Shimmer & Error
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(txLoading: true).cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminLedgerScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_ledger_shimmer')), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(txError: 'Mất kết nối sổ quỹ').cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminLedgerScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_ledger_error')), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -350));
        await tester.pump();
        await tester.tap(find.byKey(const Key('admin_ledger_retry_btn')));
        await tester.pump();
        expect(txRetry, 1);

        // Staff Shimmer & Error
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(staffLoading: true).cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminStaffScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_staff_shimmer')), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(staffError: 'Mất kết nối nhân sự').cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminStaffScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_staff_error')), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -350));
        await tester.pump();
        await tester.tap(find.byKey(const Key('admin_staff_retry_btn')));
        await tester.pump();
        expect(staffRetry, 1);

        // Permissions Shimmer & Error
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(
              rolesLoading: true,
              emptyAdminRoles: true,
            ).cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminPermissionsScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const Key('admin_permissions_shimmer')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(
              rolesError: 'Không thể tải quyền hạn',
              emptyAdminRoles: true,
            ).cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminPermissionsScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const Key('admin_permissions_error')),
          findsOneWidget,
        );
        await tester.drag(find.byType(ListView).first, const Offset(0, -350));
        await tester.pump();
        await tester.tap(find.byKey(const Key('admin_permissions_retry_btn')));
        await tester.pump();
        expect(rolesRetry, 1);

        // Dashboard Shimmer & Error
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(roomsLoading: true).cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: AdminDashboardScreen(onNavigateTab: (_) {}),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const Key('admin_dashboard_shimmer')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: baseOverrides(roomsError: 'Lỗi kết nối').cast(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: AdminDashboardScreen(onNavigateTab: (_) {}),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('admin_dashboard_error')), findsOneWidget);
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -200),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('admin_dashboard_retry_btn')));
        await tester.pump();
        expect(dashboardRetry, 1);
      },
    );
  });

  group('Small-screen 320x568 Responsive Audit (0 RenderFlex overflows)', () {
    testWidgets('all Customer & Admin screens render cleanly at 320x568',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final populatedAuthState = AuthState(
        status: AuthStatus.authenticated,
        user: _sampleSysAdmin,
      );
      final populatedAdminCtx = AdminContextState(
        currentUser: _sampleSysAdmin,
        activeStaffId: _sampleSimulatedStaff.id,
        staffUsers: [_sampleSysAdmin, _sampleSimulatedStaff],
        rolesConfig: _sampleRoles,
        hasLoadedMeta: true,
      );
      final populatedRooms = RoomsState(
        rooms: _sampleRooms,
        hasLoaded: true,
        filter: RoomsFilter.initial(),
      );
      final populatedBookings = BookingsState(
        bookings: _sampleBookings,
        hasLoaded: true,
      );
      final populatedTx = TransactionsState(
        transactions: _sampleTransactions,
        hasLoaded: true,
      );
      final populatedStaff = StaffState(
        staffUsers: [_sampleSysAdmin, _sampleSimulatedStaff],
        hasLoaded: true,
      );
      final populatedRoles = RolesState(
        roles: _sampleRoles,
        serverRoles: _sampleRoles,
        hasLoaded: true,
      );
      final populatedNotifications = AdminNotificationsState(
        notifications: [
          NotificationModel(
            id: 'notif-1',
            type: NotificationEventType.bookingCreated,
            title: 'Có đơn đặt phòng mới từ khách hàng VIP',
            message: 'Khách Nguyễn Trần Bảo Ngọc Linh Chi vừa đặt Phòng 101.',
            timestamp: DateTime(2026, 12, 1, 21, 50),
            targetTab: AdminTabIds.bookingsManagement,
          ),
        ],
        isRealtimeConnected: true,
      );

      final overflowErrors = <String>[];

      Future<void> pumpScreen(String name, Widget child) async {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              authProvider.overrideWith(
                () => _StubAuthNotifier(populatedAuthState),
              ),
              adminContextProvider.overrideWith(
                () => _StubAdminContextNotifier(populatedAdminCtx),
              ),
              adminNotificationsProvider.overrideWith(
                () => _StubAdminNotificationsNotifier(populatedNotifications),
              ),
              roomsProvider.overrideWith(
                () => _StubRoomsNotifier(populatedRooms),
              ),
              bookingsProvider.overrideWith(
                () => _StubBookingsNotifier(populatedBookings),
              ),
              transactionsProvider.overrideWith(
                () => _StubTransactionsNotifier(populatedTx),
              ),
              staffProvider.overrideWith(
                () => _StubStaffNotifier(populatedStaff),
              ),
              rolesProvider.overrideWith(
                () => _StubRolesNotifier(populatedRoles),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: child,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        final err = tester.takeException();
        if (err != null) {
          overflowErrors.add('$name -> $err');
        }
      }

      await pumpScreen('SplashScreen', const SplashScreen());
      await pumpScreen('LoginScreen', const LoginScreen());
      await pumpScreen('RegisterScreen', const RegisterScreen());
      await pumpScreen('ExploreHomeScreen', const ExploreHomeScreen());
      await pumpScreen(
        'RoomDetailScreen',
        RoomDetailScreen(roomId: '101', initialRoom: _sampleRooms.first),
      );
      await pumpScreen('MyBookingsScreen', const MyBookingsScreen());
      await pumpScreen(
        'AdminDashboardScreen',
        Scaffold(body: AdminDashboardScreen(onNavigateTab: (_) {})),
      );
      await pumpScreen('AdminRoomsScreen', const AdminRoomsScreen());
      await pumpScreen('AdminBookingsScreen', const AdminBookingsScreen());
      await pumpScreen('AdminLedgerScreen', const AdminLedgerScreen());
      await pumpScreen('AdminStaffScreen', const AdminStaffScreen());
      await pumpScreen(
        'AdminPermissionsScreen',
        const AdminPermissionsScreen(),
      );
      await pumpScreen('AdminShellScreen', const AdminShellScreen());
      await pumpScreen(
        'AdminNotificationsSheet',
        Scaffold(
          body: AdminNotificationsSheet(onNavigateTab: (_) {}),
        ),
      );
      expect(overflowErrors, isEmpty);
    });

    testWidgets(
      'LuxuryRefreshIndicator shows pull/armed/refresh pill without stretching and cleans up',
      (tester) async {
        final completer = Completer<void>();
        var refreshCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            scrollBehavior: const LuxuryScrollBehavior(),
            home: Scaffold(
              body: LuxuryRefreshIndicator(
                onRefresh: () {
                  refreshCount++;
                  return completer.future;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120, child: Center(child: Text('Item 1'))),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(RefreshIndicator), findsOneWidget);
        expect(find.byKey(const Key('luxury_refresh_pill')), findsNothing);

        final initialTop = tester.getTopLeft(find.text('Item 1')).dy;

        final gesture = await tester.startGesture(const Offset(200, 120));
        await gesture.moveBy(const Offset(0, 70));
        await tester.pump();
        expect(find.byKey(const Key('luxury_refresh_pill')), findsOneWidget);
        expect(find.text('Kéo xuống để làm mới'), findsOneWidget);
        expect(tester.getTopLeft(find.text('Item 1')).dy, initialTop);

        await gesture.moveBy(const Offset(0, 160));
        await tester.pump();
        expect(find.text('Thả ra để làm mới'), findsOneWidget);
        expect(tester.getTopLeft(find.text('Item 1')).dy, initialTop);

        await gesture.moveBy(const Offset(0, 140));
        await tester.pump();
        expect(find.text('Thả ra để làm mới'), findsOneWidget);
        expect(tester.getTopLeft(find.text('Item 1')).dy, initialTop);

        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(refreshCount, 1);
        expect(find.text('Đang cập nhật...'), findsOneWidget);

        completer.complete();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('luxury_refresh_pill')), findsNothing);
      },
    );

    testWidgets(
      'LuxuryRefreshIndicator cancels cleanly without false ready label when pull is below threshold',
      (tester) async {
        var refreshCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            scrollBehavior: const LuxuryScrollBehavior(),
            home: Scaffold(
              body: LuxuryRefreshIndicator(
                onRefresh: () async {
                  refreshCount++;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120, child: Center(child: Text('Item 1'))),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final initialTop = tester.getTopLeft(find.text('Item 1')).dy;

        // 128px drag minus ~18px touch slop = ~110px on 600px viewport:
        // past Flutter's 0.167 (100px) armed point, below 0.25 (150px) trigger.
        final gesture = await tester.startGesture(const Offset(200, 120));
        await gesture.moveBy(const Offset(0, 128));
        await tester.pump();

        expect(find.byKey(const Key('luxury_refresh_pill')), findsOneWidget);
        expect(find.text('Kéo xuống để làm mới'), findsOneWidget);
        expect(find.text('Thả ra để làm mới'), findsNothing);
        expect(tester.getTopLeft(find.text('Item 1')).dy, initialTop);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(refreshCount, 0);
        expect(find.byKey(const Key('luxury_refresh_pill')), findsNothing);
      },
    );
  });
}
