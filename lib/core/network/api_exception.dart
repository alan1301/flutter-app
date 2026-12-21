import 'dart:convert';

import 'package:dio/dio.dart';

/// Categorized network and HTTP error types.
enum ApiErrorType {
  unauthorized,
  forbidden,
  rateLimited,
  conflict,
  badRequest,
  notFound,
  serverError,
  timeout,
  noInternet,
  cancelled,
  unknown,
}

/// Typed exception parsed from [DioException] and backend `ApiResponse` errors.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
    this.originalError,
    this.rawData,
  });

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException(
          message:
              'Kết nối máy chủ quá thời gian chờ (timeout). Vui lòng thử lại.',
          type: ApiErrorType.timeout,
          statusCode: error.response?.statusCode,
          originalError: error,
        );

      case DioExceptionType.connectionError:
        return ApiException(
          message:
              'Không có kết nối mạng hoặc không thể kết nối tới máy chủ.',
          type: ApiErrorType.noInternet,
          statusCode: error.response?.statusCode,
          originalError: error,
        );

      case DioExceptionType.cancel:
        return ApiException(
          message: 'Yêu cầu đã bị hủy.',
          type: ApiErrorType.cancelled,
          statusCode: error.response?.statusCode,
          originalError: error,
        );

      case DioExceptionType.badCertificate:
        return ApiException(
          message: 'Lỗi chứng chỉ bảo mật khi kết nối tới máy chủ.',
          type: ApiErrorType.noInternet,
          statusCode: error.response?.statusCode,
          originalError: error,
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;
        final serverMessage = _extractServerMessage(responseData);
        final rawData = _extractRawData(responseData);
        return _fromStatusCode(
          statusCode: statusCode,
          serverMessage: serverMessage,
          rawData: rawData,
          originalError: error,
        );

      case DioExceptionType.unknown:
        final underlying = error.error?.toString() ?? '';
        if (underlying.contains('SocketException') ||
            underlying.contains('Failed host lookup') ||
            underlying.contains('Connection refused') ||
            underlying.contains('Network is unreachable') ||
            underlying.contains('Connection reset by peer') ||
            underlying.contains('Software caused connection abort') ||
            underlying.contains('HandshakeException') ||
            underlying.contains('HttpException')) {
          return ApiException(
            message:
                'Không có kết nối mạng hoặc không thể kết nối tới máy chủ.',
            type: ApiErrorType.noInternet,
            statusCode: error.response?.statusCode,
            originalError: error,
          );
        }
        return ApiException(
          message: 'Đã xảy ra lỗi kết nối không xác định. Vui lòng thử lại.',
          type: ApiErrorType.unknown,
          statusCode: error.response?.statusCode,
          originalError: error,
        );
    }
  }

  /// Safely maps any thrown [error] into an [ApiException] without exposing raw `toString()`.
  factory ApiException.fromError(
    Object error, {
    String fallbackMessage = 'Đã xảy ra lỗi không xác định. Vui lòng thử lại.',
  }) {
    if (error is ApiException) return error;
    if (error is DioException) return ApiException.fromDioException(error);
    return ApiException(
      message: fallbackMessage,
      type: ApiErrorType.unknown,
      originalError: error,
    );
  }

  final String message;
  final int? statusCode;
  final ApiErrorType type;
  final Object? originalError;
  final dynamic rawData;

  bool get isUnauthorized => type == ApiErrorType.unauthorized;
  bool get isForbidden => type == ApiErrorType.forbidden;
  bool get isRateLimited => type == ApiErrorType.rateLimited;
  bool get isConflict => type == ApiErrorType.conflict;
  bool get isTimeout => type == ApiErrorType.timeout;
  bool get isNetworkError => type == ApiErrorType.noInternet;

  static ApiException _fromStatusCode({
    required int? statusCode,
    required String? serverMessage,
    required dynamic rawData,
    required DioException originalError,
  }) {
    final localized = _localizeServerMessage(serverMessage, statusCode);

    if (statusCode == 401) {
      return ApiException(
        message: localized ??
            'Phiên đăng nhập đã hết hạn hoặc chưa xác thực. Vui lòng đăng nhập lại.',
        type: ApiErrorType.unauthorized,
        statusCode: 401,
        originalError: originalError,
      );
    }
    if (statusCode == 403) {
      return ApiException(
        message: localized ??
            'Từ chối truy cập: Bạn không có đủ thẩm quyền thực hiện thao tác này.',
        type: ApiErrorType.forbidden,
        statusCode: 403,
        originalError: originalError,
      );
    }
    if (statusCode == 429) {
      return ApiException(
        message: localized ??
            'Quá nhiều yêu cầu (tối đa 15 yêu cầu/phút). Vui lòng thử lại sau 1 phút.',
        type: ApiErrorType.rateLimited,
        statusCode: 429,
        originalError: originalError,
      );
    }
    if (statusCode == 409) {
      return ApiException(
        message: localized ??
            'Phòng đã có người đặt hoặc đang được giữ chỗ trong khoảng ngày đã chọn.',
        type: ApiErrorType.conflict,
        statusCode: 409,
        originalError: originalError,
        rawData: rawData,
      );
    }
    if (statusCode == 400) {
      return ApiException(
        message: localized ?? 'Dữ liệu yêu cầu không hợp lệ.',
        type: ApiErrorType.badRequest,
        statusCode: 400,
        originalError: originalError,
        rawData: rawData,
      );
    }
    if (statusCode == 404) {
      return ApiException(
        message: localized ?? 'Không tìm thấy dữ liệu yêu cầu.',
        type: ApiErrorType.notFound,
        statusCode: 404,
        originalError: originalError,
      );
    }
    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        message: localized ??
            'Lỗi hệ thống nội bộ (HTTP $statusCode). Vui lòng thử lại sau.',
        type: ApiErrorType.serverError,
        statusCode: statusCode,
        originalError: originalError,
      );
    }

    return ApiException(
      message: localized ??
          (statusCode != null
              ? 'Lỗi kết nối máy chủ (HTTP $statusCode).'
              : 'Đã xảy ra lỗi không xác định.'),
      type: ApiErrorType.unknown,
      statusCode: statusCode,
      originalError: originalError,
    );
  }

  /// Translates raw English Spring Security / HTTP status messages into Vietnamese
  /// while preserving Vietnamese messages already returned by the backend.
  static String? _localizeServerMessage(String? raw, int? statusCode) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final lower = trimmed.toLowerCase();
    if (lower == 'bad credentials' || lower.contains('bad credentials')) {
      return 'Tài khoản hoặc mật khẩu không chính xác.';
    }
    if (lower == 'user is disabled' ||
        lower.contains('user is disabled') ||
        lower == 'user account is locked' ||
        lower.contains('user account is locked')) {
      return 'Tài khoản của bạn đã bị khóa hoặc vô hiệu hóa.';
    }
    if (lower == 'unauthorized' ||
        lower.contains('full authentication is required')) {
      return 'Phiên đăng nhập đã hết hạn hoặc chưa xác thực. Vui lòng đăng nhập lại.';
    }
    if (lower == 'forbidden' || lower == 'access denied') {
      return 'Từ chối truy cập: Bạn không có đủ thẩm quyền thực hiện thao tác này.';
    }
    if (lower == 'not found') {
      return 'Không tìm thấy dữ liệu yêu cầu.';
    }
    if (lower == 'too many requests') {
      return 'Quá nhiều yêu cầu (tối đa 15 yêu cầu/phút). Vui lòng thử lại sau 1 phút.';
    }
    if (lower == 'internal server error') {
      return 'Lỗi hệ thống nội bộ. Vui lòng thử lại sau.';
    }
    if (lower == 'bad request') {
      return 'Dữ liệu yêu cầu không hợp lệ.';
    }
    return trimmed;
  }

  static String? _extractServerMessage(Object? data) {
    if (data == null) return null;
    if (data is Map) {
      final msg = data['message']?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
      final err = data['error']?.toString().trim();
      if (err != null && err.isNotEmpty) return err;
      return null;
    }
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) return null;
      if (trimmed.startsWith('{')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is Map) {
            return _extractServerMessage(decoded);
          }
        } catch (_) {
          // Ignore malformed JSON body
        }
      }
      if (!trimmed.startsWith('<')) {
        return trimmed;
      }
    }
    return null;
  }

  static dynamic _extractRawData(Object? data) {
    if (data is Map) {
      return data['data'];
    }
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.startsWith('{')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is Map) {
            return decoded['data'];
          }
        } catch (_) {
          // Ignore malformed JSON body
        }
      }
    }
    return null;
  }

  @override
  String toString() =>
      'ApiException(type: $type, statusCode: $statusCode, message: $message)';
}
