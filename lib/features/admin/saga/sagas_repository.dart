import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/booking_saga_model.dart';

/// Repository for `GET /api/public/sagas` used by `AdminSagaMonitorScreen`.
class SagasRepository {
  SagasRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches the latest 100 distributed Saga orchestration logs.
  Future<List<BookingSagaModel>> getSagas() async {
    final response = await dioClient.get<dynamic>(ApiConstants.publicSagas);
    final rawBody = response.data;
    final Map<String, dynamic> envelopeMap;
    if (rawBody is Map<String, dynamic>) {
      envelopeMap = rawBody;
    } else if (rawBody is Map) {
      envelopeMap = Map<String, dynamic>.from(rawBody);
    } else {
      throw const ApiException(
        message: 'Không thể tải danh sách Saga từ máy chủ.',
        type: ApiErrorType.unknown,
      );
    }

    final apiResponse = ApiResponse<List<BookingSagaModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu danh sách Saga không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return BookingSagaModel.fromJson(item);
          }
          if (item is Map) {
            return BookingSagaModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Bản ghi Saga không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList();
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải danh sách Saga.';
      throw ApiException(message: msg, type: ApiErrorType.badRequest);
    }

    return apiResponse.data ?? const [];
  }
}

/// Provides the singleton [SagasRepository].
final sagasRepositoryProvider = Provider<SagasRepository>(
  (ref) => SagasRepository(dioClient: ref.watch(dioClientProvider)),
);
