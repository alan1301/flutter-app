import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';

class _MemorySecureStorage extends SecureStorageService {
  _MemorySecureStorage({this.token});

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
    Map<String, dynamic>? decodedBody;
    if (options.data is Map<String, dynamic>) {
      decodedBody = options.data as Map<String, dynamic>;
    } else if (options.data is Map) {
      decodedBody = Map<String, dynamic>.from(options.data as Map);
    }
    return handler(options, decodedBody);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('AuthRepository', () {
    test('login posts usernameOrEmail/password and parses AuthResponse', () async {
      final storage = _MemorySecureStorage();
      late RequestOptions capturedOptions;
      Map<String, dynamic>? capturedBody;

      final client = DioClient(
        secureStorage: storage,
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          capturedBody = body;
          return _jsonResponse({
            'success': true,
            'message': 'Đăng nhập thành công',
            'data': {
              'token': 'jwt-admin-123',
              'type': 'Bearer',
              'id': 'NV-1',
              'username': 'admin',
              'fullName': 'NGUYỄN QUẢN LÝ',
              'name': 'NGUYỄN QUẢN LÝ',
              'email': 'admin@grandhotel.vn',
              'roleId': 'ROLE_ADMIN',
              'roleName': 'Quản Trị Viên',
              'roles': ['ROLE_ADMIN'],
              'effectivePermissions': {'VIEW_KPI': true, 'MANAGE_ROOMS': true},
            },
          });
        }),
      );

      final repo = AuthRepository(dioClient: client);
      final user = await repo.login(
        usernameOrEmail: ' admin@grandhotel.vn ',
        password: 'password123',
      );

      expect(capturedOptions.method, 'POST');
      expect(capturedOptions.path, ApiConstants.authLogin);
      expect(capturedBody, {
        'usernameOrEmail': 'admin@grandhotel.vn',
        'password': 'password123',
      });
      expect(user.token, 'jwt-admin-123');
      expect(user.hasAdminAccess, isTrue);
      expect(user.effectivePermissions['VIEW_KPI'], isTrue);
    });

    test('login surfaces HTTP 429 rate-limit ApiException', () async {
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options, body) async {
          return _jsonResponse(
            {
              'success': false,
              'message': 'Quá nhiều yêu cầu từ IP này. Vui lòng thử lại sau.',
            },
            statusCode: 429,
          );
        }),
      );

      final repo = AuthRepository(dioClient: client);
      await expectLater(
        repo.login(usernameOrEmail: 'guest', password: '123'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.message, 'message', contains('Quá nhiều yêu cầu')),
        ),
      );
    });

    test('register sends full CCCD + Base64 payload and parses JWT token', () async {
      Map<String, dynamic>? capturedBody;
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedBody = body;
          return _jsonResponse({
            'success': true,
            'message': 'Đăng ký thành công',
            'data': {
              'token': 'jwt-customer-456',
              'type': 'Bearer',
              'id': 'U-10',
              'username': 'an@example.com',
              'fullName': 'NGUYỄN VĂN AN',
              'name': 'NGUYỄN VĂN AN',
              'email': 'an@example.com',
              'phone': '0901234567',
              'cccd': '079095001234',
              'cccdFront': 'data:image/jpeg;base64,FRONT',
              'cccdBack': 'data:image/jpeg;base64,BACK',
              'roleId': 'ROLE_USER',
              'roles': ['ROLE_USER'],
              'effectivePermissions': {},
            },
          });
        }),
      );

      final repo = AuthRepository(dioClient: client);
      final user = await repo.register(
        const RegisterPayload(
          fullName: 'nguyễn văn an',
          phone: '0901234567',
          email: 'an@example.com',
          dob: '1995-04-20',
          gender: 'Nam',
          nationality: 'Việt Nam',
          address: 'Quận 1, TP.HCM',
          cccd: '079095001234',
          cccdDate: '2022-01-10',
          cccdPlace: 'Cục CS QLHC',
          cccdFront: 'data:image/jpeg;base64,FRONT',
          cccdBack: 'data:image/jpeg;base64,BACK',
          password: 'password123',
        ),
      );

      expect(capturedBody?['username'], 'an@example.com');
      expect(capturedBody?['fullName'], 'NGUYỄN VĂN AN');
      expect(capturedBody?['cccdFront'], 'data:image/jpeg;base64,FRONT');
      expect(capturedBody?['cccdBack'], 'data:image/jpeg;base64,BACK');
      expect(capturedBody?['avatar'], 'N');
      expect(user.token, 'jwt-customer-456');
      expect(user.hasAdminAccess, isFalse);
    });

    test('getMe and updateProfile parse user even when backend omits token', () async {
      final storage = _MemorySecureStorage(token: 'stored-jwt');
      var unauthorizedFired = false;
      String? lastMethod;
      String? lastAuthHeader;

      final client = DioClient(
        secureStorage: storage,
        onUnauthorized: () => unauthorizedFired = true,
        httpClientAdapter: _StubAdapter((options, body) async {
          lastMethod = options.method;
          lastAuthHeader = options.headers['Authorization']?.toString();
          if (options.path == ApiConstants.authMe) {
            return _jsonResponse({
              'success': true,
              'message': 'Thành công',
              'data': {
                'token': null,
                'id': 'U-10',
                'username': 'an@example.com',
                'fullName': 'NGUYỄN VĂN AN',
                'roleId': 'ROLE_USER',
                'roles': ['ROLE_USER'],
                'effectivePermissions': {'BOOK_ROOM': true},
              },
            });
          }
          return _jsonResponse({
            'success': true,
            'message': 'Cập nhật hồ sơ thành công',
            'data': {
              'token': null,
              'id': 'U-10',
              'username': 'an@example.com',
              'fullName': 'NGUYỄN VĂN BÌNH',
              'name': 'NGUYỄN VĂN BÌNH',
              'cccd': '079099887766',
              'roleId': 'ROLE_USER',
              'roles': ['ROLE_USER'],
            },
          });
        }),
      );

      final repo = AuthRepository(dioClient: client);
      final me = await repo.getMe();
      expect(lastMethod, 'GET');
      expect(lastAuthHeader, 'Bearer stored-jwt');
      expect(me.effectivePermissions['BOOK_ROOM'], isTrue);
      expect(unauthorizedFired, isFalse);

      final updated = await repo.updateProfile(
        const ProfileUpdatePayload(
          fullName: 'Nguyễn Văn Bình',
          phone: '0909998887',
          dob: '1994-03-15',
          gender: 'Nam',
          nationality: 'Việt Nam',
          address: 'Quận 3, TP.HCM',
          cccd: '079099887766',
          cccdDate: '2023-05-01',
          cccdPlace: 'Cục CS QLHC',
        ),
      );
      expect(lastMethod, 'PUT');
      expect(updated.displayName, 'NGUYỄN VĂN BÌNH');
      expect(updated.cccd, '079099887766');
    });
  });
}
