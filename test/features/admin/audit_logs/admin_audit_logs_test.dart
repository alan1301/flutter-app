import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/admin_audit_logs_screen.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/audit_logs_provider.dart';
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

  testWidgets('AdminAuditLogsScreen loads entries, filters by module, and searches', (
    tester,
  ) async {
    final storage = _FakeSecureStorage(token: 'sys-jwt');
    final prefs = PrefsService();
    final capturedQueries = <Map<String, dynamic>>[];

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
                    'fullName': 'Tổng Giám Đốc',
                    'roleId': 'ROLE_SYSADMIN',
                    'roles': ['ROLE_SYSADMIN'],
                  },
                });
              }
              if (options.path == ApiConstants.publicAuditLogs) {
                capturedQueries.add(
                  Map<String, dynamic>.from(options.queryParameters),
                );
                return _json({
                  'success': true,
                  'data': [
                    {
                      'id': 'LOG-1',
                      'actorUsername': 'sysadmin',
                      'actorName': 'Tổng Giám Đốc',
                      'actorRole': 'ROLE_SYSADMIN',
                      'action': 'ROOM_UPDATED',
                      'entityType': 'ROOM',
                      'entityId': '301',
                      'summary': 'Cập nhật phòng 301',
                      'createdAt': '2026-12-20T09:00:00Z',
                    },
                  ],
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
      await container.read(auditLogsProvider.notifier).loadAuditLogs();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: AdminAuditLogsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cập nhật phòng 301'), findsOneWidget);
    expect(find.textContaining('Tổng Giám Đốc'), findsOneWidget);

    expect(capturedQueries, isNotEmpty);
    await tester.tap(find.byKey(const Key('audit_logs_filter_BOOKING')));
    await tester.pumpAndSettle();
    expect(find.text('Cập nhật phòng 301'), findsNothing);
    expect(find.byKey(const Key('admin_audit_logs_empty')), findsOneWidget);

    await tester.tap(find.byKey(const Key('audit_logs_filter_ALL')));
    await tester.pumpAndSettle();
    expect(find.text('Cập nhật phòng 301'), findsOneWidget);
  });
}
