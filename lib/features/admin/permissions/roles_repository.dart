import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Repository encapsulating RBAC role endpoints from `PublicApiController.java`.
class RolesRepository {
  RolesRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches roles via `GET /public/roles` and applies [RbacHelper.dedupeRoles].
  Future<List<RoleModel>> getRoles() async {
    final response = await dioClient.get<dynamic>(ApiConstants.publicRoles);
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tải cấu hình vai trò từ máy chủ.',
    );

    final apiResponse = ApiResponse<List<RoleModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu cấu hình vai trò không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return RoleModel.fromJson(item);
          }
          if (item is Map) {
            return RoleModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Dữ liệu vai trò không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList(growable: false);
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải cấu hình vai trò.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return RbacHelper.dedupeRoles(apiResponse.data ?? const []);
  }

  /// Creates or updates a role definition via `PUT /public/roles/{id}`.
  Future<RoleModel> updateRole(RoleModel role) async {
    final canonicalId = RbacHelper.normalizeRoleId(role.id);
    if (canonicalId.isEmpty) {
      throw const ApiException(
        message: 'Mã vai trò không hợp lệ.',
        type: ApiErrorType.badRequest,
      );
    }

    final normalizedRole = role.copyWith(id: canonicalId);
    final response = await dioClient.put<dynamic>(
      ApiConstants.publicRoleById(canonicalId),
      data: normalizedRole.toJson(),
    );

    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể lưu cấu hình vai trò lên máy chủ.',
    );

    final apiResponse = ApiResponse<RoleModel>.fromJson(
      envelopeMap,
      (data) {
        if (data is Map<String, dynamic>) {
          return RoleModel.fromJson(data);
        }
        if (data is Map) {
          return RoleModel.fromJson(Map<String, dynamic>.from(data));
        }
        throw const ApiException(
          message: 'Không thể lưu cấu hình vai trò lên máy chủ.',
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success || apiResponse.data == null) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể cập nhật vai trò phân quyền.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data!;
  }

  /// Deletes a custom role definition via `DELETE /public/roles/{id}`.
  Future<void> deleteRole(String roleId) async {
    final canonicalId = RbacHelper.normalizeRoleId(roleId);
    if (canonicalId.isEmpty) {
      throw const ApiException(
        message: 'Mã vai trò không hợp lệ.',
        type: ApiErrorType.badRequest,
      );
    }

    final response = await dioClient.delete<dynamic>(
      ApiConstants.publicRoleById(canonicalId),
    );
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể xóa vai trò này.',
    );
    final apiResponse = ApiResponse<dynamic>.fromJson(
      envelopeMap,
      (data) => data,
    );
    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể xóa vai trò này.';
      throw ApiException(message: msg, type: ApiErrorType.badRequest);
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

/// Provides the singleton [RolesRepository].
final rolesRepositoryProvider = Provider<RolesRepository>(
  (ref) => RolesRepository(dioClient: ref.watch(dioClientProvider)),
);
