import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/audit_log_model.dart';

/// Repository encapsulating system audit log queries (`GET /public/audit-logs`).
class AuditLogsRepository {
  AuditLogsRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches recent audit logs with optional filters.
  Future<List<AuditLogModel>> getAuditLogs({
    String? entityType,
    String? action,
    String? search,
    int? limit,
  }) async {
    final query = <String, dynamic>{
      if (entityType != null &&
          entityType.trim().isNotEmpty &&
          entityType.trim().toUpperCase() != 'ALL')
        'entityType': entityType.trim(),
      if (action != null && action.trim().isNotEmpty) 'action': action.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (limit != null && limit > 0) 'limit': limit,
    };

    final response = await dioClient.get<dynamic>(
      ApiConstants.publicAuditLogs,
      queryParameters: query.isEmpty ? null : query,
    );

    final rawBody = response.data;
    final Map<String, dynamic> envelopeMap;
    if (rawBody is Map<String, dynamic>) {
      envelopeMap = rawBody;
    } else if (rawBody is Map) {
      envelopeMap = Map<String, dynamic>.from(rawBody);
    } else {
      throw const ApiException(
        message: 'Không thể tải nhật ký hoạt động từ máy chủ.',
        type: ApiErrorType.unknown,
      );
    }

    final apiResponse = ApiResponse<List<AuditLogModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu nhật ký hoạt động không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return AuditLogModel.fromJson(item);
          }
          if (item is Map) {
            return AuditLogModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Bản ghi nhật ký hoạt động không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList(growable: false);
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải nhật ký hoạt động.';
      throw ApiException(message: msg, type: ApiErrorType.badRequest);
    }

    return apiResponse.data ?? const [];
  }
}

/// Provides the singleton [AuditLogsRepository].
final auditLogsRepositoryProvider = Provider<AuditLogsRepository>(
  (ref) => AuditLogsRepository(dioClient: ref.watch(dioClientProvider)),
);
