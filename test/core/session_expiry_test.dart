import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
}
