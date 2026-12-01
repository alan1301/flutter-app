import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Standard API response envelope matching `ApiResponse.java`: `{success, message, data}`.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, [
    T Function(Object? json)? fromJsonT,
  ]) {
    final rawData = json['data'];
    T? parsedData;
    if (rawData != null) {
      if (fromJsonT != null) {
        parsedData = fromJsonT(rawData);
      } else if (rawData is T) {
        parsedData = rawData;
      }
    }

    return ApiResponse<T>(
      success: JsonHelpers.parseBool(json['success']),
      message: JsonHelpers.parseString(json['message']),
      data: parsedData,
    );
  }

  final bool success;
  final String message;
  final T? data;

  static ApiResponse<T> ok<T>(T? data, {String message = 'Thành công'}) {
    return ApiResponse<T>(
      success: true,
      message: message,
      data: data,
    );
  }

  static ApiResponse<T> error<T>(String message) {
    return ApiResponse<T>(
      success: false,
      message: message,
      data: null,
    );
  }

  Map<String, dynamic> toJson([Object? Function(T value)? toJsonT]) {
    final currentData = data;
    return {
      'success': success,
      'message': message,
      'data': currentData == null
          ? null
          : (toJsonT != null ? toJsonT(currentData) : currentData),
    };
  }
}
