import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/app.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/app_language.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/loyalty_utils.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_shell_screen.dart';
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

final _sampleRooms = [
  {
    'id': '101',
    'name': 'Deluxe Ocean View',
    'type': 'Deluxe',
    'price': 2500000,
    'status': RoomStatus.available,
    'beds': '1 Giường King',
    'size': '38 m²',
    'view': 'Hướng biển',
    'maxGuests': 2,
  },
];

final _sampleSysAdmin = {
  'id': 'NV-SYS',
  'username': 'sysadmin',
  'fullName': 'TỔNG GIÁM ĐỐC',
  'roleId': 'ROLE_SYSADMIN',
  'roleName': 'Quản trị hệ thống',
  'roles': ['ROLE_SYSADMIN'],
};

final _sampleRoles = [
  {
    'id': 'ROLE_SYSADMIN',
    'name': 'Quản trị hệ thống',
    'permissions': {for (final p in PermissionKeys.all) p: true},
  },
];

ResponseBody _stubBackend(RequestOptions options) {
  return switch (options.path) {
    ApiConstants.authMe => _json({'success': true, 'data': _sampleSysAdmin}),
    ApiConstants.publicRooms => _json({'success': true, 'data': _sampleRooms}),
    ApiConstants.publicBookings => _json({'success': true, 'data': const []}),
    ApiConstants.publicTransactions =>
      _json({'success': true, 'data': const []}),
    ApiConstants.publicRoles => _json({'success': true, 'data': _sampleRoles}),
    ApiConstants.publicStaff =>
      _json({'success': true, 'data': [_sampleSysAdmin]}),
    _ => _json({'success': true, 'data': const []}),
  };
}

void main() {
  setUp(() {
    AppL10n.current = AppLanguage.vi;
    SharedPreferences.setMockInitialValues({});
  });

  group('DomainL10n & CurrencyFormatter unit tests', () {
    test('translates statuses, roles, add-ons, room meta, and tiers accurately', () {
      expect(DomainL10n.status('Trống', isEn: true), 'Available');
      expect(DomainL10n.status('Đang thuê', isEn: true), 'Occupied');
      expect(DomainL10n.status('Chờ check-in', isEn: true), 'Pending check-in');
      expect(DomainL10n.status('AVAILABLE', isEn: false), 'Còn trống');

      expect(DomainL10n.roleName('ROLE_RECEPTIONIST', isEn: true), 'Receptionist');
      expect(DomainL10n.roleName('Lễ tân', isEn: true), 'Receptionist');
      expect(DomainL10n.roleName('ROLE_SYSADMIN', isEn: false), 'Quản trị hệ thống');

      expect(
        DomainL10n.addon('Buffet Sáng Michelin', isEn: true),
        'Michelin Breakfast Buffet',
      );
      expect(
        DomainL10n.addon('Đưa Đón Sân Bay', isEn: false),
        'Đưa Đón Sân Bay',
      );

      expect(
        DomainL10n.roomMeta('1 giường King · Hướng biển', isEn: true),
        '1 King Bed · Ocean View',
      );
      expect(
        DomainL10n.roomType('Hạng phòng khác', isEn: true),
        'Other Room Category',
      );

      final vipMeta = getLoyaltyTierMeta('VIP', isEn: true);
      expect(vipMeta.label, 'Priority Tier');
      expect(vipMeta.shortLabel, 'Priority');

      expect(DomainL10n.sagaType('CREATE_BOOKING', isEn: true), 'Create booking');
      expect(DomainL10n.sagaStepAction('COMPENSATE', isEn: true), 'Compensate');
      expect(DomainL10n.permissionGroups(isEn: true), same(kPermissionGroupsEn));
      expect(DomainL10n.permissionGroups(isEn: false), same(kPermissionGroups));
    });

    test('CurrencyFormatter keeps VND while localizing compact units', () {
      expect(CurrencyFormatter.formatVND(1500000), '1.500.000 ₫');
      expect(CurrencyFormatter.formatCompactVND(12500000, isEn: false), '12.5Tr');
      expect(CurrencyFormatter.formatCompactVND(12500000, isEn: true), '12.5M');
      expect(CurrencyFormatter.formatCompactVND(1200000000, isEn: false), '1.2Tỷ');
      expect(CurrencyFormatter.formatCompactVND(1200000000, isEn: true), '1.2B');
    });
  });

  group('Quick Language Switcher widget & persistence tests', () {
    testWidgets(
      'Customer app defaults to VI, switches to EN on tap, and persists preference',
      (tester) async {
        final storage = _FakeSecureStorage();
        final prefs = PrefsService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStorageServiceProvider.overrideWithValue(storage),
              prefsServiceProvider.overrideWithValue(prefs),
              dioClientProvider.overrideWith((ref) {
                return DioClient(
                  secureStorage: storage,
                  onUnauthorized: () {},
                  httpClientAdapter:
                      _StubAdapter((options) async => _stubBackend(options)),
                );
              }),
            ],
            child: const GrandHotelApp(),
          ),
        );

        await tester.pumpAndSettle();

        // Default Vietnamese bottom navigation tabs
        expect(find.text('Khám phá'), findsOneWidget);
        expect(find.text('Đơn của tôi'), findsOneWidget);
        expect(find.text('Tài khoản'), findsOneWidget);

        // Tap EN button in quick switcher directly on main screen
        final enButton = find.byKey(const ValueKey('lang_en_btn'));
        expect(enButton, findsOneWidget);
        await tester.tap(enButton);
        await tester.pumpAndSettle();

        expect(find.text('Explore'), findsOneWidget);
        expect(find.text('My Bookings'), findsOneWidget);
        expect(find.text('Account'), findsOneWidget);

        final savedPrefs = await SharedPreferences.getInstance();
        expect(savedPrefs.getString(PrefsService.languageCodeKey), 'en');
      },
    );

    testWidgets(
      'Boots directly in English when SharedPreferences has app_language_code=en',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          PrefsService.languageCodeKey: 'en',
        });
        final storage = _FakeSecureStorage();
        final prefs = PrefsService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              secureStorageServiceProvider.overrideWithValue(storage),
              prefsServiceProvider.overrideWithValue(prefs),
              dioClientProvider.overrideWith((ref) {
                return DioClient(
                  secureStorage: storage,
                  onUnauthorized: () {},
                  httpClientAdapter:
                      _StubAdapter((options) async => _stubBackend(options)),
                );
              }),
            ],
            child: const GrandHotelApp(),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Explore'), findsOneWidget);
        expect(find.text('My Bookings'), findsOneWidget);
        expect(find.text('Account'), findsOneWidget);
      },
    );

    testWidgets(
      'AdminShellScreen compactPill switches tab title, drawer labels, and StatusBadge without overflow at 320px',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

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
                  onUnauthorized: () {},
                  httpClientAdapter:
                      _StubAdapter((options) async => _stubBackend(options)),
                );
              }),
            ],
            child: const GrandHotelApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Starts in Vietnamese
        expect(find.byType(AdminShellScreen), findsOneWidget);
        expect(find.text('Tổng quan'), findsWidgets);
        expect(find.byKey(const ValueKey('lang_toggle_pill')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Toggle to English via AppBar compactPill
        await tester.tap(find.byKey(const ValueKey('lang_toggle_pill')));
        await tester.pumpAndSettle();

        expect(find.text('Overview'), findsWidgets);
        expect(tester.takeException(), isNull);

        // Verify StatusBadge switches cleanly
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: const [Locale('vi'), Locale('en')],
            home: Scaffold(
              body: Column(
                children: [
                  StatusBadge.fromStatus('Trống'),
                  StatusBadge.fromStatus('Đang thuê'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Available'), findsOneWidget);
        expect(find.text('Occupied'), findsOneWidget);
      },
    );
  });
}
