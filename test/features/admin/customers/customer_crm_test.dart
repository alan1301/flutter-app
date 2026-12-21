import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/widgets/loyalty_tier_badge.dart';
import 'package:hotel_mobile_app/features/admin/customers/admin_customers_screen.dart';
import 'package:hotel_mobile_app/features/admin/customers/customer_detail_sheet.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('CustomerFlagBadge hides NORMAL and NONE flags', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              CustomerFlagBadge(flagStatus: 'NORMAL'),
              CustomerFlagBadge(flagStatus: 'NONE'),
              CustomerFlagBadge(flagStatus: 'WATCHLIST'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Bình thường'), findsNothing);
    expect(find.text('Cần lưu ý'), findsOneWidget);
  });

  testWidgets('AdminCustomersScreen uses new KPI fields, sort=spent, and quick KPI filters', (
    tester,
  ) async {
    final storage = _FakeSecureStorage(token: 'sys-jwt');
    final prefs = PrefsService();
    final customerQueries = <Map<String, dynamic>>[];

    final container = ProviderContainer(
      overrides: [
        secureStorageServiceProvider.overrideWithValue(storage),
        prefsServiceProvider.overrideWithValue(prefs),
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
                return _json({
                  'success': true,
                  'data': [
                    {
                      'id': 'ROLE_SYSADMIN',
                      'name': 'SysAdmin',
                      'permissions': {for (final p in PermissionKeys.all) p: true},
                    },
                  ],
                });
              }
              if (options.path == ApiConstants.publicCustomers &&
                  options.method == 'GET') {
                customerQueries.add(
                  Map<String, dynamic>.from(options.queryParameters),
                );
                return _json({
                  'success': true,
                  'data': {
                    'items': [
                      {
                        'id': 'CUST-1',
                        'fullName': 'Trần Mỹ Linh',
                        'phone': '0911223344',
                        'computedTier': 'GOLD',
                        'effectiveTier': 'GOLD',
                        'flagStatus': 'NORMAL',
                        'hasAccount': true,
                        'returningGuest': true,
                        'completedStays': 4,
                        'totalNights': 9,
                        'trustScore': 96,
                        'daysUntilBirthday': 3,
                        'notesCount': 2,
                        'totalSpent': 12500000,
                      },
                    ],
                    'kpi': {
                      'totalCustomers': 40,
                      'returningCustomers': 18,
                      'vipAndGoldCount': 9,
                      'upcomingBirthdaysCount': 3,
                      'watchlistCount': 2,
                      'retentionRate': 45,
                      'activeStaysCount': 5,
                    },
                  },
                });
              }
              return _json({'success': true, 'data': const []});
            }),
          );
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.runAsync(() async {
      await container.read(authProvider.notifier).initialize();
      await container.read(adminContextProvider.notifier).loadStaffAndRoles();
      await container.read(customersProvider.notifier).loadCustomers();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: AdminCustomersScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(customerQueries.first['sortBy'], 'spent');
    expect(find.text('Trần Mỹ Linh'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.textContaining('45%'), findsOneWidget);
    expect(find.byKey(const Key('customers_kpi_vip_gold')), findsOneWidget);
    expect(find.byKey(const Key('customers_sort_dropdown')), findsOneWidget);

    await tester.tap(find.byKey(const Key('customers_kpi_vip_gold')));
    await tester.pumpAndSettle();
    expect(customerQueries.last['tier'], 'VIP');
  });

  testWidgets('CustomerDetailSheet sends NORMAL flag and hides flagReason when NORMAL', (
    tester,
  ) async {
    final storage = _FakeSecureStorage(token: 'sys-jwt');
    final prefs = PrefsService();
    Map<String, dynamic>? savedCrmPayload;

    const customerId = 'CUST-99';

    final container = ProviderContainer(
      overrides: [
        secureStorageServiceProvider.overrideWithValue(storage),
        prefsServiceProvider.overrideWithValue(prefs),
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
                return _json({
                  'success': true,
                  'data': [
                    {
                      'id': 'ROLE_SYSADMIN',
                      'name': 'SysAdmin',
                      'permissions': {for (final p in PermissionKeys.all) p: true},
                    },
                  ],
                });
              }
              if (options.path == ApiConstants.publicCustomerById('CUST-99')) {
                return _json({
                  'success': true,
                  'data': {
                    'profile': {
                      'id': 'CUST-99',
                      'fullName': 'Phạm Hoàng',
                      'phone': '0909887766',
                      'flagStatus': 'NORMAL',
                      'preferredChannel': 'ZALO',
                      'computedTier': 'SILVER',
                      'effectiveTier': 'SILVER',
                      'trustScore': 98,
                    },
                    'careNotes': const [],
                    'bookings': const [],
                  },
                });
              }
              if (options.path == ApiConstants.publicCustomerCrm('CUST-99') &&
                  options.method == 'PUT') {
                savedCrmPayload =
                    Map<String, dynamic>.from(options.data as Map);
                return _json({
                  'success': true,
                  'data': {
                    'profile': {
                      'id': 'CUST-99',
                      'fullName': 'Phạm Hoàng',
                      'phone': '0909887766',
                      'flagStatus': savedCrmPayload!['flagStatus'],
                      'preferredChannel': savedCrmPayload!['preferredChannel'],
                      'computedTier': 'SILVER',
                      'effectiveTier': 'SILVER',
                      'trustScore': 98,
                    },
                    'careNotes': const [],
                    'bookings': const [],
                  },
                });
              }
              return _json({'success': true, 'data': const []});
            }),
          );
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.runAsync(() async {
      await container.read(authProvider.notifier).initialize();
      await container.read(adminContextProvider.notifier).loadStaffAndRoles();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: CustomerDetailSheet(customerId: customerId),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('customer_flag_reason_field')), findsNothing);
    final overviewScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final flagDropdown = find.byKey(const Key('customer_flag_dropdown'));
    await tester.scrollUntilVisible(
      flagDropdown,
      200,
      scrollable: overviewScrollable,
    );
    await tester.pumpAndSettle();
    expect(flagDropdown, findsOneWidget);

    final saveBtn = find.byKey(const Key('customer_save_crm_btn'));
    await tester.scrollUntilVisible(
      saveBtn,
      200,
      scrollable: overviewScrollable,
    );
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(savedCrmPayload, isNotNull);
    expect(savedCrmPayload?['flagStatus'], 'NORMAL');
  });
}
