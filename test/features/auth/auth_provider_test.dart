import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySecureStorage extends SecureStorageService {
  _InMemorySecureStorage({this.token});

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

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this.handler);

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

ResponseBody _json(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ProviderContainer _createContainer({
  required _InMemorySecureStorage storage,
  required PrefsService prefs,
  required Future<ResponseBody> Function(RequestOptions options) onRequest,
}) {
  return ProviderContainer(
    overrides: [
      secureStorageServiceProvider.overrideWithValue(storage),
      prefsServiceProvider.overrideWithValue(prefs),
      dioClientProvider.overrideWith((ref) {
        return DioClient(
          secureStorage: storage,
          onUnauthorized: () =>
              ref.read(authProvider.notifier).handleSessionExpired(),
          httpClientAdapter: _StubHttpClientAdapter(onRequest),
        );
      }),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthNotifier', () {
    test('initialize transitions to guest when no token is stored', () async {
      final storage = _InMemorySecureStorage();
      final prefs = PrefsService();
      var networkCalled = false;

      final container = _createContainer(
        storage: storage,
        prefs: prefs,
        onRequest: (options) async {
          networkCalled = true;
          return _json({'success': true, 'data': {}});
        },
      );
      addTearDown(container.dispose);

      expect(container.read(authProvider).isInitializing, isTrue);
      await container.read(authProvider.notifier).initialize();

      final state = container.read(authProvider);
      expect(networkCalled, isFalse);
      expect(state.isGuest, isTrue);
      expect(state.user, isNull);
    });

    test('initialize validates stored token via GET /auth/me and syncs permissions', () async {
      final storage = _InMemorySecureStorage(token: 'valid-jwt');
      final prefs = PrefsService();

      final container = _createContainer(
        storage: storage,
        prefs: prefs,
        onRequest: (options) async {
          expect(options.path, ApiConstants.authMe);
          expect(options.headers['Authorization'], 'Bearer valid-jwt');
          return _json({
            'success': true,
            'message': 'OK',
            'data': {
              'token': null,
              'id': 'NV-1',
              'username': 'manager',
              'fullName': 'TRẦN QUẢN LÝ',
              'name': 'TRẦN QUẢN LÝ',
              'roleId': 'ROLE_MANAGER',
              'roleName': 'Quản Lý',
              'roles': ['ROLE_MANAGER'],
              'effectivePermissions': {'VIEW_KPI': true, 'MANAGE_ROOMS': true},
            },
          });
        },
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();

      final state = container.read(authProvider);
      expect(state.isAuthenticated, isTrue);
      expect(state.hasAdminAccess, isTrue);
      expect(state.user?.token, 'valid-jwt');
      expect(state.effectivePermissions['VIEW_KPI'], isTrue);
      expect(await prefs.readActiveStaffId(), 'NV-1');
      expect((await prefs.readCachedUser())?.id, 'NV-1');
    });

    test('initialize clears token and reverts to guest on 401 or 403', () async {
      for (final code in [401, 403]) {
        SharedPreferences.setMockInitialValues({});
        final storage = _InMemorySecureStorage(token: 'expired-jwt');
        final prefs = PrefsService();
        await prefs.saveCachedUser(
          const UserModel(id: 'U-1', username: 'old', roleId: 'ROLE_USER'),
        );

        final container = _createContainer(
          storage: storage,
          prefs: prefs,
          onRequest: (options) async {
            return _json({'success': false, 'message': 'Forbidden'}, statusCode: code);
          },
        );

        await container.read(authProvider.notifier).initialize();

        expect(container.read(authProvider).isGuest, isTrue);
        expect(await storage.readToken(), isNull);
        expect(await prefs.readCachedUser(), isNull);
        container.dispose();
      }
    });

    test('login, updateProfile (preserving token), and logout lifecycle', () async {
      final storage = _InMemorySecureStorage();
      final prefs = PrefsService();

      final container = _createContainer(
        storage: storage,
        prefs: prefs,
        onRequest: (options) async {
          if (options.path == ApiConstants.authLogin) {
            return _json({
              'success': true,
              'message': 'OK',
              'data': {
                'token': 'customer-jwt-789',
                'type': 'Bearer',
                'id': 'U-7',
                'username': 'khach@example.com',
                'fullName': 'LÊ THỊ HOA',
                'name': 'LÊ THỊ HOA',
                'email': 'khach@example.com',
                'roleId': 'ROLE_USER',
                'roles': ['ROLE_USER'],
                'effectivePermissions': {},
              },
            });
          }
          if (options.path == ApiConstants.authProfile) {
            return _json({
              'success': true,
              'message': 'Cập nhật hồ sơ thành công',
              'data': {
                'token': null,
                'id': 'U-7',
                'username': 'khach@example.com',
                'fullName': 'LÊ THỊ HOA',
                'name': 'LÊ THỊ HOA',
                'email': 'khach@example.com',
                'cccd': '079199001122',
                'roleId': 'ROLE_USER',
                'roles': ['ROLE_USER'],
                'effectivePermissions': {},
              },
            });
          }
          return _json({'success': false, 'message': 'Not found'}, statusCode: 404);
        },
      );
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      final loggedIn = await notifier.login(
        usernameOrEmail: 'khach@example.com',
        password: 'password123',
      );

      expect(loggedIn, isNotNull);
      expect(await storage.readToken(), 'customer-jwt-789');
      expect(container.read(authProvider).isAuthenticated, isTrue);
      expect(container.read(authProvider).hasAdminAccess, isFalse);

      final updated = await notifier.updateProfile(
        const ProfileUpdatePayload(
          fullName: 'Lê Thị Hoa',
          phone: '0912345678',
          dob: '1997-08-12',
          gender: 'Nữ',
          nationality: 'Việt Nam',
          address: 'Đà Nẵng',
          cccd: '079199001122',
          cccdDate: '2022-06-01',
          cccdPlace: 'Cục CS QLHC',
        ),
      );

      expect(updated?.cccd, '079199001122');
      expect(container.read(authProvider).user?.token, 'customer-jwt-789');
      expect((await prefs.readCachedUser())?.cccd, '079199001122');

      await notifier.logout();

      expect(container.read(authProvider).isGuest, isTrue);
      expect(container.read(authProvider).user, isNull);
      expect(await storage.readToken(), isNull);
      expect(await prefs.readCachedUser(), isNull);
    });

    test('register authenticates immediately and login exposes 429 rate limit state', () async {
      final storage = _InMemorySecureStorage();
      final prefs = PrefsService();

      final container = _createContainer(
        storage: storage,
        prefs: prefs,
        onRequest: (options) async {
          if (options.path == ApiConstants.authLogin) {
            return _json(
              {'success': false, 'message': 'Quá nhiều yêu cầu đăng nhập.'},
              statusCode: 429,
            );
          }
          return _json({
            'success': true,
            'message': 'Đăng ký thành công',
            'data': {
              'token': 'new-user-jwt',
              'id': 'U-99',
              'username': 'vip@example.com',
              'fullName': 'PHẠM MINH',
              'name': 'PHẠM MINH',
              'email': 'vip@example.com',
              'cccd': '079095111222',
              'roleId': 'ROLE_USER',
              'roles': ['ROLE_USER'],
            },
          });
        },
      );
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      final failedLogin = await notifier.login(
        usernameOrEmail: 'vip@example.com',
        password: 'wrong',
      );
      expect(failedLogin, isNull);
      expect(container.read(authProvider).isRateLimited, isTrue);
      expect(
        container.read(authProvider).errorMessage,
        contains('Quá nhiều yêu cầu'),
      );

      final registered = await notifier.register(
        const RegisterPayload(
          fullName: 'Phạm Minh',
          phone: '0903334445',
          email: 'vip@example.com',
          dob: '1993-02-14',
          gender: 'Nam',
          nationality: 'Việt Nam',
          address: 'Hà Nội',
          cccd: '079095111222',
          cccdDate: '2021-10-10',
          cccdPlace: 'Cục CS QLHC',
          password: 'password123',
        ),
      );
      expect(registered, isNotNull);
      expect(container.read(authProvider).isAuthenticated, isTrue);
      expect(container.read(authProvider).errorMessage, isNull);
      expect(await storage.readToken(), 'new-user-jwt');
    });
  });
}
