import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/booking_conflict_model.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Repository encapsulating booking and transaction API endpoints.
class BookingsRepository {
  BookingsRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches bookings via `GET /public/bookings` (returns own bookings for customers, all for staff).
  Future<List<BookingModel>> getBookings() async {
    final response = await dioClient.get<dynamic>(ApiConstants.publicBookings);
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tải danh sách đơn đặt phòng từ máy chủ.',
    );

    final apiResponse = ApiResponse<List<BookingModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu danh sách đơn đặt phòng không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return BookingModel.fromJson(item);
          }
          if (item is Map) {
            return BookingModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Dữ liệu đơn đặt phòng không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList();
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải danh sách đơn đặt phòng.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const [];
  }

  /// Updates booking status (and optional minibar / payment amounts) via `PUT /public/bookings/{id}/status`.
  Future<BookingModel> updateBookingStatus(
    String id,
    String status, {
    double? minibar,
    double? paidAmount,
    double? remainingAmount,
  }) async {
    final response = await dioClient.put<dynamic>(
      ApiConstants.publicBookingStatus(id),
      queryParameters: <String, dynamic>{
        'status': status,
        'minibar': ?minibar,
        'paidAmount': ?paidAmount,
        'remainingAmount': ?remainingAmount,
      },
    );

    return _parseEnvelope<BookingModel>(
      response.data,
      fromJson: BookingModel.fromJson,
      fallbackError: 'Không thể cập nhật trạng thái đơn đặt phòng lúc này.',
    );
  }

  /// Changes the room assigned to an existing booking via `PUT /public/bookings/{id}/change-room`.
  Future<BookingModel> changeBookingRoom(
    String bookingId,
    String targetRoomId,
  ) async {
    final response = await dioClient.put<dynamic>(
      ApiConstants.publicBookingChangeRoom(bookingId),
      queryParameters: <String, dynamic>{
        'targetRoomId': targetRoomId,
      },
    );

    return _parseEnvelope<BookingModel>(
      response.data,
      fromJson: BookingModel.fromJson,
      fallbackError: 'Không thể đổi phòng cho đơn đặt phòng lúc này.',
    );
  }

  /// Creates a booking via `POST /public/bookings` with optional `X-Idempotency-Key`
  /// and `simulatePaymentFailure` flag. Throws [BookingConflictApiException] on HTTP 409.
  Future<BookingModel> createBooking(
    BookingModel booking, {
    String? idempotencyKey,
    bool simulatePaymentFailure = false,
  }) async {
    final cleanKey = idempotencyKey?.trim();
    try {
      final response = await dioClient.post<dynamic>(
        ApiConstants.publicBookings,
        data: booking.toJson(),
        queryParameters: simulatePaymentFailure
            ? const <String, dynamic>{'simulatePaymentFailure': true}
            : null,
        options: (cleanKey != null && cleanKey.isNotEmpty)
            ? Options(headers: <String, dynamic>{'X-Idempotency-Key': cleanKey})
            : null,
      );

      return _parseEnvelope<BookingModel>(
        response.data,
        fromJson: BookingModel.fromJson,
        fallbackError: 'Không thể tạo đơn đặt phòng lúc này.',
      );
    } on ApiException catch (e) {
      if (e.isConflict) {
        BookingConflictPayload? payload;
        final raw = e.rawData;
        if (raw is Map<String, dynamic>) {
          payload = BookingConflictPayload.fromJson(raw);
        } else if (raw is Map) {
          payload = BookingConflictPayload.fromJson(
            Map<String, dynamic>.from(raw),
          );
        }
        throw BookingConflictApiException(
          message: e.message,
          conflict: payload,
        );
      }
      rethrow;
    }
  }

  /// Confirms customer VietQR payment for a held booking via `POST /public/bookings/{id}/confirm-payment`.
  Future<({BookingModel booking, TransactionModel? transaction})>
      confirmBookingPayment(
    String bookingId,
    Map<String, dynamic>? txPayload,
  ) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.publicBookingConfirmPayment(bookingId),
      data: txPayload ?? const <String, dynamic>{},
    );

    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể xác nhận thanh toán VietQR lúc này.',
    );

    final apiResponse = ApiResponse<Map<String, dynamic>>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) return data;
        if (data is Map) return Map<String, dynamic>.from(data);
        throw const ApiException(
          message: 'Phản hồi xác nhận thanh toán không hợp lệ.',
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success || apiResponse.data == null) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể xác nhận thanh toán VietQR lúc này.';
      throw ApiException(message: msg, type: ApiErrorType.badRequest);
    }

    final payload = apiResponse.data!;
    final rawBooking = payload['booking'];
    if (rawBooking is! Map) {
      throw const ApiException(
        message: 'Không nhận được thông tin đơn đặt phòng sau thanh toán.',
        type: ApiErrorType.unknown,
      );
    }
    final booking = BookingModel.fromJson(
      rawBooking is Map<String, dynamic>
          ? rawBooking
          : Map<String, dynamic>.from(rawBooking),
    );

    TransactionModel? transaction;
    final rawTx = payload['transaction'];
    if (rawTx is Map) {
      transaction = TransactionModel.fromJson(
        rawTx is Map<String, dynamic>
            ? rawTx
            : Map<String, dynamic>.from(rawTx),
      );
    }

    return (booking: booking, transaction: transaction);
  }

  /// Creates a payment transaction via `POST /public/transactions`.
  Future<TransactionModel> createTransaction(
    TransactionModel transaction,
  ) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.publicTransactions,
      data: transaction.toJson(),
    );

    return _parseEnvelope<TransactionModel>(
      response.data,
      fromJson: TransactionModel.fromJson,
      fallbackError: 'Không thể ghi nhận giao dịch thanh toán lúc này.',
    );
  }

  Map<String, dynamic> _extractEnvelopeMap(
    Object? rawBody, {
    required String fallbackError,
  }) {
    if (rawBody is Map<String, dynamic>) {
      return rawBody;
    }
    if (rawBody is Map) {
      return Map<String, dynamic>.from(rawBody);
    }
    throw ApiException(
      message: fallbackError,
      type: ApiErrorType.unknown,
    );
  }

  T _parseEnvelope<T>(
    Object? rawBody, {
    required T Function(Map<String, dynamic> json) fromJson,
    required String fallbackError,
  }) {
    final envelopeMap = _extractEnvelopeMap(
      rawBody,
      fallbackError: fallbackError,
    );

    final apiResponse = ApiResponse<T>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) {
          return fromJson(data);
        }
        if (data is Map) {
          return fromJson(Map<String, dynamic>.from(data));
        }
        throw ApiException(
          message: fallbackError,
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success || apiResponse.data == null) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : fallbackError;
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data!;
  }
}

/// Provides the singleton [BookingsRepository].
final bookingsRepositoryProvider = Provider<BookingsRepository>(
  (ref) => BookingsRepository(dioClient: ref.watch(dioClientProvider)),
);
