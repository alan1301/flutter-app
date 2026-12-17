import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Repository encapsulating public room catalog endpoints from `PublicApiController.java`.
class RoomsRepository {
  RoomsRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches all hotel rooms via `GET /public/rooms` (works in Guest & Authenticated modes).
  Future<List<RoomModel>> getRooms() async {
    final response = await dioClient.get<dynamic>(ApiConstants.publicRooms);
    final rawBody = response.data;

    final Map<String, dynamic> envelopeMap;
    if (rawBody is Map<String, dynamic>) {
      envelopeMap = rawBody;
    } else if (rawBody is Map) {
      envelopeMap = Map<String, dynamic>.from(rawBody);
    } else {
      throw const ApiException(
        message: 'Không thể tải danh sách phòng từ máy chủ.',
        type: ApiErrorType.unknown,
      );
    }

    final apiResponse = ApiResponse<List<RoomModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu danh sách phòng không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return RoomModel.fromJson(item);
          }
          if (item is Map) {
            return RoomModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Dữ liệu phòng không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList();
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải danh sách phòng.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const [];
  }

  /// Fetches date-range room availability via `GET /public/rooms/availability`.
  Future<List<RoomModel>> getRoomsAvailability({
    required String checkIn,
    required String checkOut,
    String type = 'ALL',
    int? guests,
  }) async {
    final response = await dioClient.get<dynamic>(
      ApiConstants.publicRoomsAvailability,
      queryParameters: <String, dynamic>{
        'checkIn': checkIn.trim(),
        'checkOut': checkOut.trim(),
        'type': type.trim().isNotEmpty ? type.trim() : 'ALL',
        if (guests != null && guests > 0) 'guests': guests,
      },
    );
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể kiểm tra lịch phòng trống lúc này.',
    );

    final apiResponse = ApiResponse<List<RoomModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu lịch phòng trống không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return RoomModel.fromJson(item);
          }
          if (item is Map) {
            return RoomModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Dữ liệu phòng trống không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList();
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể kiểm tra lịch phòng trống.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const [];
  }

  /// Fetches per-room booked & held dates via `GET /public/rooms/{id}/calendar`.
  Future<RoomCalendarModel> getRoomCalendar(
    String roomId, {
    String? from,
    String? to,
  }) async {
    final response = await dioClient.get<dynamic>(
      ApiConstants.publicRoomCalendar(roomId),
      queryParameters: <String, dynamic>{
        if (from != null && from.trim().isNotEmpty) 'from': from.trim(),
        if (to != null && to.trim().isNotEmpty) 'to': to.trim(),
      },
    );
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tải lịch trống của phòng.',
    );

    final apiResponse = ApiResponse<RoomCalendarModel>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) {
          return RoomCalendarModel.fromJson(data);
        }
        if (data is Map) {
          return RoomCalendarModel.fromJson(Map<String, dynamic>.from(data));
        }
        throw const ApiException(
          message: 'Dữ liệu lịch phòng không hợp lệ.',
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success || apiResponse.data == null) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải lịch trống của phòng.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data!;
  }

  /// Creates or updates a room via `POST /public/rooms`.
  Future<RoomModel> saveRoom(RoomModel room) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.publicRooms,
      data: room.toJson(),
    );
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể lưu thông tin phòng lên máy chủ.',
    );

    final apiResponse = ApiResponse<RoomModel>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) {
          return RoomModel.fromJson(data);
        }
        if (data is Map) {
          return RoomModel.fromJson(Map<String, dynamic>.from(data));
        }
        throw const ApiException(
          message: 'Dữ liệu phòng trả về không hợp lệ.',
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success || apiResponse.data == null) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể lưu thông tin phòng.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data!;
  }

  /// Deletes a room by [roomId] via `DELETE /public/rooms/{id}`.
  Future<void> deleteRoom(String roomId) async {
    final response = await dioClient.delete<dynamic>(
      ApiConstants.publicRoomById(roomId),
    );
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể xóa phòng lúc này.',
    );

    final apiResponse = ApiResponse<dynamic>.fromJson(envelopeMap);
    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể xóa phòng.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }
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
}

/// Provides the singleton [RoomsRepository].
final roomsRepositoryProvider = Provider<RoomsRepository>(
  (ref) => RoomsRepository(dioClient: ref.watch(dioClientProvider)),
);
