import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';

void main() {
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

      // Vietnamese backend error messages must pass through verbatim.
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
}
