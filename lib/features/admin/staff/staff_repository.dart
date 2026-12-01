import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Request payload matching `StaffRequest.java` for `POST /public/staff`.
@immutable
class StaffSavePayload {
  const StaffSavePayload({
    this.id,
    required this.name,
    this.fullName,
    this.username,
    this.email,
    this.phone,
    required this.roleId,
    this.roleName,
    this.status,
    this.active,
    this.password,
    this.lastLogin,
  });

  final String? id;
  final String name;
  final String? fullName;
  final String? username;
  final String? email;
  final String? phone;
  final String roleId;
  final String? roleName;
  final String? status;
  final bool? active;
  final String? password;
  final String? lastLogin;

  Map<String, dynamic> toJson() {
    final trimmedName = name.trim();
    final resolvedFullName =
        (fullName != null && fullName!.trim().isNotEmpty)
            ? fullName!.trim()
            : trimmedName;
    final trimmedPassword = password?.trim() ?? '';

    return <String, dynamic>{
      if (id != null && id!.trim().isNotEmpty) 'id': id!.trim(),
      if (username != null && username!.trim().isNotEmpty)
        'username': username!.trim(),
      'name': trimmedName,
      'fullName': resolvedFullName,
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      if (phone != null) 'phone': phone!.trim(),
      'roleId': roleId.trim(),
      if (roleName != null && roleName!.trim().isNotEmpty)
        'roleName': roleName!.trim(),
      if (status != null && status!.trim().isNotEmpty) 'status': status!.trim(),
      if (active != null) 'active': active,
      if (lastLogin != null && lastLogin!.trim().isNotEmpty)
        'lastLogin': lastLogin!.trim(),
      // Omit blank passwords on edit so @Pattern(regexp="^$|.{6,100}") validates cleanly.
      if (trimmedPassword.isNotEmpty) 'password': trimmedPassword,
    };
  }
}

/// Repository encapsulating staff management endpoints from `PublicApiController.java`.
class StaffRepository {
  StaffRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches internal staff accounts via `GET /public/staff`.
  Future<List<UserModel>> getStaff() async {
    final response = await dioClient.get<dynamic>(ApiConstants.publicStaff);
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tải danh sách nhân sự từ máy chủ.',
    );

    final apiResponse = ApiResponse<List<UserModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu danh sách nhân sự không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return UserModel.fromJson(item);
          }
          if (item is Map) {
            return UserModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Dữ liệu nhân sự không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList(growable: false);
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải danh sách nhân sự.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const [];
  }

  /// Creates or updates a staff account via `POST /public/staff`.
  Future<UserModel> saveStaff(StaffSavePayload payload) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.publicStaff,
      data: payload.toJson(),
    );

    return _parseUserEnvelope(
      response.data,
      fallbackError: 'Không thể lưu thông tin nhân sự lên máy chủ.',
    );
  }

  /// Toggles active/locked status of a staff account via `PATCH /public/staff/{id}/toggle-status`.
  Future<UserModel> toggleStaffStatus(String id) async {
    final response = await dioClient.patch<dynamic>(
      ApiConstants.publicStaffToggleStatus(id),
    );

    return _parseUserEnvelope(
      response.data,
      fallbackError: 'Không thể thay đổi trạng thái tài khoản nhân sự.',
    );
  }

  /// Deletes a staff account via `DELETE /public/staff/{id}`.
  Future<void> deleteStaff(String id) async {
    final response = await dioClient.delete<dynamic>(
      ApiConstants.publicStaffById(id),
    );
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể xóa tài khoản nhân sự.',
    );

    final apiResponse = ApiResponse<dynamic>.fromJson(envelopeMap);
    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể xóa tài khoản nhân sự.';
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

  UserModel _parseUserEnvelope(
    Object? rawBody, {
    required String fallbackError,
  }) {
    final envelopeMap = _extractEnvelopeMap(
      rawBody,
      fallbackError: fallbackError,
    );

    final apiResponse = ApiResponse<UserModel>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) {
          return UserModel.fromJson(data);
        }
        if (data is Map) {
          return UserModel.fromJson(Map<String, dynamic>.from(data));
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

/// Provides the singleton [StaffRepository].
final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => StaffRepository(dioClient: ref.watch(dioClientProvider)),
);
