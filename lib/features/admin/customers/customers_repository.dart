import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/api_response.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/models/customer_crm_model.dart';

/// Repository encapsulating Customer Information & CSKH (Guest CRM) endpoints.
class CustomersRepository {
  CustomersRepository({required this.dioClient});

  final DioClient dioClient;

  /// Fetches customer profiles and KPI summary via `GET /public/customers`.
  Future<CustomerListResponse> getCustomers({
    String? search,
    String? tier,
    String? flagStatus,
    String? segment,
    bool upcomingBirthday = false,
    String sortBy = 'lastStay',
  }) async {
    final query = <String, dynamic>{
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (tier != null && tier.trim().isNotEmpty && tier != 'ALL')
        'tier': tier.trim(),
      if (flagStatus != null &&
          flagStatus.trim().isNotEmpty &&
          flagStatus != 'ALL')
        'flagStatus': flagStatus.trim(),
      if (segment != null && segment.trim().isNotEmpty && segment != 'ALL')
        'segment': segment.trim(),
      if (upcomingBirthday) 'upcomingBirthday': true,
      if (sortBy.trim().isNotEmpty) 'sortBy': sortBy.trim(),
    };

    final response = await dioClient.get<dynamic>(
      ApiConstants.publicCustomers,
      queryParameters: query,
    );
    final envelope = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tải danh sách khách hàng từ máy chủ.',
    );

    final apiResponse = ApiResponse<CustomerListResponse>.fromJson(
      envelope,
      (data) {
        if (data is Map<String, dynamic>) {
          return CustomerListResponse.fromJson(data);
        }
        if (data is Map) {
          return CustomerListResponse.fromJson(Map<String, dynamic>.from(data));
        }
        throw const ApiException(
          message: 'Dữ liệu danh sách khách hàng không hợp lệ.',
          type: ApiErrorType.unknown,
        );
      },
    );

    if (!apiResponse.success) {
      throw ApiException(
        message: apiResponse.message.trim().isNotEmpty
            ? apiResponse.message.trim()
            : 'Không thể tải danh sách khách hàng.',
        type: ApiErrorType.badRequest,
      );
    }

    return apiResponse.data ?? const CustomerListResponse();
  }

  /// Looks up a single customer by phone or CCCD via `GET /public/customers/lookup`.
  Future<CustomerSummaryModel?> lookupCustomer({
    String? phone,
    String? cccd,
  }) async {
    final query = <String, dynamic>{
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (cccd != null && cccd.trim().isNotEmpty) 'cccd': cccd.trim(),
    };
    if (query.isEmpty) return null;

    final response = await dioClient.get<dynamic>(
      ApiConstants.publicCustomerLookup,
      queryParameters: query,
    );
    final envelope = _extractEnvelopeMap(
      response.data,
      fallbackError: 'Không thể tra cứu thông tin khách hàng.',
    );
    final apiResponse = ApiResponse<CustomerSummaryModel?>.fromJson(
      envelope,
      (data) {
        if (data == null) return null;
        if (data is Map<String, dynamic>) {
          return CustomerSummaryModel.fromJson(data);
        }
        if (data is Map) {
          return CustomerSummaryModel.fromJson(Map<String, dynamic>.from(data));
        }
        return null;
      },
    );
    return apiResponse.success ? apiResponse.data : null;
  }

  /// Loads full customer details via `GET /public/customers/{id}`.
  Future<CustomerDetailModel> getCustomerDetail(String id) async {
    final response = await dioClient.get<dynamic>(
      ApiConstants.publicCustomerById(id),
    );
    return _parseDetailEnvelope(
      response.data,
      fallbackError: 'Không thể tải thông tin khách hàng.',
    );
  }

  /// Updates CRM fields / flag status / manual tier override via `PUT /public/customers/{id}/crm`.
  Future<CustomerDetailModel> updateCustomerCrm(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await dioClient.put<dynamic>(
      ApiConstants.publicCustomerCrm(id),
      data: payload,
    );
    return _parseDetailEnvelope(
      response.data,
      fallbackError: 'Không thể cập nhật thông tin CSKH.',
    );
  }

  /// Appends a shift handover / care note via `POST /public/customers/{id}/notes`.
  Future<CustomerDetailModel> addCustomerNote(
    String id, {
    required String category,
    required String content,
  }) async {
    final response = await dioClient.post<dynamic>(
      ApiConstants.publicCustomerNotes(id),
      data: {
        'category': category,
        'content': content.trim(),
      },
    );
    return _parseDetailEnvelope(
      response.data,
      fallbackError: 'Không thể thêm ghi chú CSKH.',
    );
  }

  /// Deletes a care note via `DELETE /public/customers/{id}/notes/{noteId}`.
  Future<CustomerDetailModel> deleteCustomerNote(
    String id,
    String noteId,
  ) async {
    final response = await dioClient.delete<dynamic>(
      ApiConstants.publicCustomerNoteById(id, noteId),
    );
    return _parseDetailEnvelope(
      response.data,
      fallbackError: 'Không thể xóa ghi chú CSKH.',
    );
  }

  Map<String, dynamic> _extractEnvelopeMap(
    Object? rawBody, {
    required String fallbackError,
  }) {
    if (rawBody is Map<String, dynamic>) return rawBody;
    if (rawBody is Map) return Map<String, dynamic>.from(rawBody);
    throw ApiException(message: fallbackError, type: ApiErrorType.unknown);
  }

  CustomerDetailModel _parseDetailEnvelope(
    Object? rawBody, {
    required String fallbackError,
  }) {
    final envelope = _extractEnvelopeMap(rawBody, fallbackError: fallbackError);
    final apiResponse = ApiResponse<CustomerDetailModel>.fromJson(
      envelope,
      (data) {
        if (data is Map<String, dynamic>) {
          return CustomerDetailModel.fromJson(data);
        }
        if (data is Map) {
          return CustomerDetailModel.fromJson(Map<String, dynamic>.from(data));
        }
        throw ApiException(message: fallbackError, type: ApiErrorType.unknown);
      },
    );
    if (!apiResponse.success || apiResponse.data == null) {
      throw ApiException(
        message: apiResponse.message.trim().isNotEmpty
            ? apiResponse.message.trim()
            : fallbackError,
        type: ApiErrorType.badRequest,
      );
    }
    return apiResponse.data!;
  }
}

/// Provides the singleton [CustomersRepository].
final customersRepositoryProvider = Provider<CustomersRepository>(
  (ref) => CustomersRepository(dioClient: ref.watch(dioClientProvider)),
);
