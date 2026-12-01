import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/utils/image_base64_helper.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSecureStorageService extends SecureStorageService {
  _FakeSecureStorageService({this.initialToken});

  String? initialToken;

  @override
  Future<void> saveToken(String token) async {
    initialToken = token.trim().isEmpty ? null : token.trim();
  }

  @override
  Future<String?> readToken() async => initialToken;

  @override
  Future<void> deleteToken() async {
    initialToken = null;
  }

  @override
  Future<bool> hasToken() async =>
      initialToken != null && initialToken!.isNotEmpty;

  @override
  Future<void> clearAll() async {
    initialToken = null;
  }
}

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('ApiResponse', () {
    test('parses generic object and error payloads', () {
      final okResp = ApiResponse<RoomModel>.fromJson(
        {
          'success': true,
          'message': 'Thành công',
          'data': {
            'id': '101',
            'name': 'Deluxe',
            'type': 'Standard',
            'price': 1200000,
            'status': 'Trống',
          },
        },
        (data) => RoomModel.fromJson(data! as Map<String, dynamic>),
      );

      expect(okResp.success, isTrue);
      expect(okResp.data?.id, '101');

      final errResp = ApiResponse<Object?>.fromJson({
        'success': false,
        'message': 'Token hết hạn',
        'data': null,
      });

      expect(errResp.success, isFalse);
      expect(errResp.message, 'Token hết hạn');
      expect(errResp.data, isNull);
    });
  });

  group('ApiException', () {
    DioException makeBadResponse(int statusCode, Object? data) {
      final req = RequestOptions(path: '/public/bookings');
      return DioException(
        requestOptions: req,
        response: Response(requestOptions: req, statusCode: statusCode, data: data),
        type: DioExceptionType.badResponse,
      );
    }

    test('maps 401, 403, 429, timeout, and connectionError', () {
      final ex401 = ApiException.fromDioException(
        makeBadResponse(401, {'success': false, 'message': 'Chưa xác thực'}),
      );
      expect(ex401.isUnauthorized, isTrue);
      expect(ex401.statusCode, 401);
      expect(ex401.message, 'Chưa xác thực');

      final ex403 = ApiException.fromDioException(makeBadResponse(403, null));
      expect(ex403.isForbidden, isTrue);
      expect(ex403.statusCode, 403);

      final ex429 = ApiException.fromDioException(makeBadResponse(429, null));
      expect(ex429.isRateLimited, isTrue);
      expect(ex429.statusCode, 429);
      expect(ex429.message, contains('15 yêu cầu/phút'));

      final exTimeout = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/rooms'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(exTimeout.isTimeout, isTrue);

      final exOffline = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/public/rooms'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(exOffline.isNetworkError, isTrue);
    });
  });

  group('DioClient & AuthInterceptor', () {
    test('configures 20s timeouts, attaches Bearer token, and invokes onUnauthorized on 401', () async {
      final storage = _FakeSecureStorageService(initialToken: 'secret-jwt');
      var unauthorizedCount = 0;

      late RequestOptions capturedOptions;
      final client = DioClient(
        secureStorage: storage,
        onUnauthorized: () {
          unauthorizedCount++;
        },
        httpClientAdapter: _StubHttpClientAdapter((options) async {
          capturedOptions = options;
          if (options.path == ApiConstants.publicBookings) {
            return ResponseBody.fromString(
              jsonEncode({'success': false, 'message': 'Unauthorized'}),
              401,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.path == ApiConstants.authLogin) {
            return ResponseBody.fromString(
              jsonEncode({'success': false, 'message': 'Sai mật khẩu'}),
              401,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': []}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }),
      );

      expect(client.dio.options.baseUrl, ApiConstants.baseUrl);
      expect(client.dio.options.connectTimeout, const Duration(seconds: 20));
      expect(client.dio.options.receiveTimeout, const Duration(seconds: 20));
      expect(client.dio.options.sendTimeout, const Duration(seconds: 20));

      final okRes = await client.get<Map<String, dynamic>>(ApiConstants.publicRooms);
      expect(okRes.statusCode, 200);
      expect(capturedOptions.headers['Authorization'], 'Bearer secret-jwt');
      expect(unauthorizedCount, 0);

      await expectLater(
        client.get<Map<String, dynamic>>(ApiConstants.publicBookings),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(unauthorizedCount, 1);

      // 401 on /auth/login must NOT trigger onUnauthorized callback
      await expectLater(
        client.post<Map<String, dynamic>>(ApiConstants.authLogin, data: {}),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Sai mật khẩu')),
      );
      expect(unauthorizedCount, 1);
    });
  });

  group('PrefsService', () {
    test('persists cached_user, active_staff_id, and capped read_notification_ids', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PrefsService();

      const user = UserModel(
        id: 'NV-1',
        username: 'admin1',
        name: 'Admin',
        roleId: 'ROLE_ADMIN',
        roles: ['ROLE_ADMIN'],
      );
      await prefs.saveCachedUser(user);
      expect(await prefs.readCachedUser(), user);

      await prefs.saveActiveStaffId('NV-99');
      expect(await prefs.readActiveStaffId(), 'NV-99');

      final manyIds = List<String>.generate(250, (i) => 'notif-$i');
      await prefs.saveReadNotificationIds(manyIds);
      final storedIds = await prefs.readReadNotificationIds();
      expect(storedIds.length, PrefsService.maxReadNotificationIds);
      expect(storedIds.first, 'notif-50');
      expect(storedIds.last, 'notif-249');

      await prefs.markNotificationRead('notif-extra');
      final afterMark = await prefs.readReadNotificationIds();
      expect(afterMark.length, PrefsService.maxReadNotificationIds);
      expect(afterMark.last, 'notif-extra');

      await prefs.clearSessionData();
      expect(await prefs.readCachedUser(), isNull);
      expect(await prefs.readActiveStaffId(), isNull);
    });
  });

  group('ImageBase64Helper', () {
    test('encodes and decodes data:image/jpeg;base64 payloads', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 255]);
      final dataUri = ImageBase64Helper.encodeBytesToDataUri(bytes);

      expect(dataUri, startsWith('data:image/jpeg;base64,'));
      expect(ImageBase64Helper.decodeDataUri(dataUri), bytes);
      expect(ImageBase64Helper.decodeDataUri(''), isNull);
    });
  });
}
