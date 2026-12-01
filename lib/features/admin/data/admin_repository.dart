import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Repository encapsulating admin/staff operational endpoints (`transactions`, `roles`, `staff`).
class AdminRepository {
  AdminRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches all financial transactions via `GET /public/transactions`.
  Future<List<TransactionModel>> getTransactions() {
    return _getList<TransactionModel>(
      path: ApiConstants.publicTransactions,
      fromJson: TransactionModel.fromJson,
      invalidEnvelopeMessage: 'Không thể tải danh sách giao dịch từ máy chủ.',
      invalidDataMessage: 'Dữ liệu danh sách giao dịch không hợp lệ.',
      invalidItemMessage: 'Dữ liệu giao dịch không đúng định dạng.',
      failedMessage: 'Không thể tải danh sách giao dịch.',
    );
  }

  /// Fetches RBAC roles via `GET /public/roles` and deduplicates by canonical role ID.
  Future<List<RoleModel>> getRoles() async {
    final parsed = await _getList<RoleModel>(
      path: ApiConstants.publicRoles,
      fromJson: RoleModel.fromJson,
      invalidEnvelopeMessage: 'Không thể tải cấu hình vai trò từ máy chủ.',
      invalidDataMessage: 'Dữ liệu cấu hình vai trò không hợp lệ.',
      invalidItemMessage: 'Dữ liệu vai trò không đúng định dạng.',
      failedMessage: 'Không thể tải cấu hình vai trò.',
    );
    return RbacHelper.dedupeRoles(parsed);
  }

  /// Fetches internal staff accounts via `GET /public/staff`.
  Future<List<UserModel>> getStaff() {
    return _getList<UserModel>(
      path: ApiConstants.publicStaff,
      fromJson: UserModel.fromJson,
      invalidEnvelopeMessage: 'Không thể tải danh sách nhân sự từ máy chủ.',
      invalidDataMessage: 'Dữ liệu danh sách nhân sự không hợp lệ.',
      invalidItemMessage: 'Dữ liệu nhân sự không đúng định dạng.',
      failedMessage: 'Không thể tải danh sách nhân sự.',
    );
  }

  Future<List<T>> _getList<T>({
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
    required String invalidEnvelopeMessage,
    required String invalidDataMessage,
    required String invalidItemMessage,
    required String failedMessage,
  }) async {
    final response = await dioClient.get<dynamic>(path);
    final rawBody = response.data;
    final Map<String, dynamic> envelopeMap;
    if (rawBody is Map<String, dynamic>) {
      envelopeMap = rawBody;
    } else if (rawBody is Map) {
      envelopeMap = Map<String, dynamic>.from(rawBody);
    } else {
      throw ApiException(
        message: invalidEnvelopeMessage,
        type: ApiErrorType.unknown,
      );
    }

    final apiResponse = ApiResponse<List<T>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw ApiException(
            message: invalidDataMessage,
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return fromJson(item);
          }
          if (item is Map) {
            return fromJson(Map<String, dynamic>.from(item));
          }
          throw ApiException(
            message: invalidItemMessage,
            type: ApiErrorType.unknown,
          );
        }).toList(growable: false);
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : failedMessage;
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const [];
  }
}

/// Provides the singleton [AdminRepository].
final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(dioClient: ref.watch(dioClientProvider)),
);
