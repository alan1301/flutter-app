import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Repository encapsulating financial ledger endpoints from `PublicApiController.java`.
class TransactionsRepository {
  TransactionsRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches all financial transactions via `GET /public/transactions`.
  Future<List<TransactionModel>> getTransactions() async {
    final response =
        await dioClient.get<dynamic>(ApiConstants.publicTransactions);
    final envelopeMap = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tải danh sách giao dịch từ máy chủ.',
    );

    final apiResponse = ApiResponse<List<TransactionModel>>.fromJson(
      envelopeMap,
      (data) {
        if (data is! List) {
          throw const ApiException(
            message: 'Dữ liệu danh sách giao dịch không hợp lệ.',
            type: ApiErrorType.unknown,
          );
        }
        return data.map((item) {
          if (item is Map<String, dynamic>) {
            return TransactionModel.fromJson(item);
          }
          if (item is Map) {
            return TransactionModel.fromJson(Map<String, dynamic>.from(item));
          }
          throw const ApiException(
            message: 'Dữ liệu giao dịch không đúng định dạng.',
            type: ApiErrorType.unknown,
          );
        }).toList(growable: false);
      },
    );

    if (!apiResponse.success) {
      final msg = apiResponse.message.trim().isNotEmpty
          ? apiResponse.message.trim()
          : 'Không thể tải danh sách giao dịch.';
      throw ApiException(
        message: msg,
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const [];
  }

  /// Creates a manual or payment transaction via `POST /public/transactions`.
  Future<TransactionModel> createTransaction(
    TransactionModel transaction,
  ) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.publicTransactions,
      data: transaction.toJson(),
    );

    return _parseEnvelope(
      response.data,
      fromJson: TransactionModel.fromJson,
      fallbackError: 'Không thể ghi nhận giao dịch thu chi lúc này.',
    );
  }

  /// Confirms a pending VietQR transaction via `PUT /public/transactions/{id}/confirm`.
  Future<TransactionModel> confirmTransaction(String id) async {
    final response = await dioClient.put<dynamic>(
      ApiConstants.publicTransactionConfirm(id),
    );

    return _parseEnvelope(
      response.data,
      fromJson: TransactionModel.fromJson,
      fallbackError: 'Không thể xác nhận giao dịch lúc này.',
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

  TransactionModel _parseEnvelope(
    Object? rawBody, {
    required TransactionModel Function(Map<String, dynamic> json) fromJson,
    required String fallbackError,
  }) {
    final envelopeMap = _extractEnvelopeMap(
      rawBody,
      fallbackError: fallbackError,
    );

    final apiResponse = ApiResponse<TransactionModel>.fromJson(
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

/// Provides the singleton [TransactionsRepository].
final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(dioClient: ref.watch(dioClientProvider)),
);
