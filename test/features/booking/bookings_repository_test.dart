import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

class _MemorySecureStorage extends SecureStorageService {
  _MemorySecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;

  @override
  Future<void> clearAll() async => token = null;
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(
    RequestOptions options,
    Map<String, dynamic>? body,
  ) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, dynamic>? body;
    if (options.data is Map<String, dynamic>) {
      body = options.data as Map<String, dynamic>;
    } else if (options.data is Map) {
      body = Map<String, dynamic>.from(options.data as Map);
    }
    return handler(options, body);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('BookingsRepository', () {
    test('createBooking posts BookingModel to /public/bookings and returns persisted booking', () async {
      late RequestOptions capturedOptions;
      Map<String, dynamic>? capturedBody;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          capturedBody = body;
          return _jsonResponse({
            'success': true,
            'message': 'Đặt phòng thành công',
            'data': {
              ...?body,
              'id': 'BK-SERVER01',
            },
          });
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      const requestBooking = BookingModel(
        id: 'BK-TEMP01',
        userId: 'U-10',
        username: 'khach@email.com',
        customerName: 'NGUYỄN VĂN AN',
        phone: '0901234567',
        cccd: '079095001234',
        roomId: '101',
        roomName: 'Deluxe Ocean',
        checkIn: '2026-12-05',
        checkOut: '2026-12-07',
        nights: 2,
        addons: [AddonPrices.breakfastMichelin, AddonPrices.lotusSpa],
        totalAmount: 4000000,
        depositAmount: 2000000,
        depositMethod: PaymentMethod.vietQr,
        paidAmount: 0,
        remainingAmount: 4000000,
        status: BookingStatus.pendingCheckIn,
      );

      final saved = await repo.createBooking(requestBooking);

      expect(capturedOptions.method, 'POST');
      expect(capturedOptions.path, ApiConstants.publicBookings);
      expect(capturedOptions.headers['Authorization'], 'Bearer cust-jwt');
      expect(capturedBody?['roomId'], '101');
      expect(capturedBody?['depositMethod'], 'VietQR');
      expect(saved.id, 'BK-SERVER01');
      expect(saved.addons, [AddonPrices.breakfastMichelin, AddonPrices.lotusSpa]);
    });

    test('createTransaction posts VietQR pending confirmation transaction to /public/transactions', () async {
      late RequestOptions capturedOptions;
      Map<String, dynamic>? capturedBody;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          capturedBody = body;
          return _jsonResponse({
            'success': true,
            'message': 'Tạo giao dịch thu chi thành công',
            'data': {
              ...?body,
              'id': 'TX-SERVER01',
            },
          });
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      const tx = TransactionModel(
        id: 'TX-TEMP01',
        bookingId: 'BK-SERVER01',
        customerName: 'NGUYỄN VĂN AN',
        type: 'Đặt cọc phòng (2.000.000 ₫)',
        method: PaymentMethod.vietQr,
        amount: 2000000,
        staff: 'Cổng Online VietQR',
        status: TransactionStatus.pendingConfirmation,
      );

      final saved = await repo.createTransaction(tx);

      expect(capturedOptions.method, 'POST');
      expect(capturedOptions.path, ApiConstants.publicTransactions);
      expect(capturedBody?['bookingId'], 'BK-SERVER01');
      expect(capturedBody?['method'], 'VietQR');
      expect(capturedBody?['status'], 'Chờ xác nhận');
      expect(capturedBody?['staff'], 'Cổng Online VietQR');
      expect(saved.id, 'TX-SERVER01');
    });

    test('createBooking throws ApiException when server rejects request', () async {
      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          return _jsonResponse(
            {
              'success': false,
              'message': 'Phòng này hiện không còn trống để đặt.',
            },
            statusCode: 400,
          );
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      await expectLater(
        repo.createBooking(
          const BookingModel(
            id: 'BK-1',
            customerName: 'NGUYỄN VĂN AN',
            roomId: '101',
            checkIn: '2026-12-05',
            checkOut: '2026-12-06',
          ),
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Phòng này hiện không còn trống để đặt.',
          ),
        ),
      );
    });

    test('getBookings fetches /public/bookings with Bearer token and parses list', () async {
      late RequestOptions capturedOptions;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'BK-101',
                'userId': 'U-10',
                'username': 'khach@email.com',
                'customerName': 'NGUYỄN VĂN AN',
                'roomId': '101',
                'roomName': 'Deluxe Ocean',
                'checkIn': '2026-12-05',
                'checkOut': '2026-12-07',
                'nights': 2,
                'totalAmount': 4000000,
                'depositAmount': 2000000,
                'paidAmount': 0,
                'remainingAmount': 4000000,
                'status': BookingStatus.pendingCheckIn,
              },
              {
                'id': 'BK-102',
                'userId': 'U-10',
                'customerName': 'NGUYỄN VĂN AN',
                'roomId': '202',
                'checkIn': '2026-11-01',
                'checkOut': '2026-11-02',
                'nights': 1,
                'totalAmount': 2500000,
                'depositAmount': 1250000,
                'paidAmount': 2500000,
                'remainingAmount': 0,
                'status': BookingStatus.completed,
              },
            ],
          });
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      final bookings = await repo.getBookings();

      expect(capturedOptions.method, 'GET');
      expect(capturedOptions.path, ApiConstants.publicBookings);
      expect(capturedOptions.headers['Authorization'], 'Bearer cust-jwt');
      expect(bookings, hasLength(2));
      expect(bookings[0].id, 'BK-101');
      expect(bookings[0].isPendingCheckIn, isTrue);
      expect(bookings[1].id, 'BK-102');
      expect(bookings[1].isCompleted, isTrue);
    });

    test('getBookings throws ApiException when response payload is invalid or fails', () async {
      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          return _jsonResponse(
            {
              'success': false,
              'message': 'Phiên đăng nhập hết hạn',
            },
            statusCode: 401,
          );
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      await expectLater(
        repo.getBookings(),
        throwsA(isA<ApiException>()),
      );
    });

    test('updateBookingStatus sends PUT /public/bookings/{id}/status with query params', () async {
      late RequestOptions capturedOptions;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'message': 'Cập nhật trạng thái thành công',
            'data': {
              'id': 'BK-101',
              'customerName': 'NGUYỄN VĂN AN',
              'roomId': '101',
              'checkIn': '2026-12-05',
              'checkOut': '2026-12-07',
              'status': BookingStatus.cancelled,
              'paidAmount': 500000,
              'remainingAmount': 3500000,
            },
          });
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      final updated = await repo.updateBookingStatus(
        'BK-101',
        BookingStatus.cancelled,
        paidAmount: 500000,
        remainingAmount: 3500000,
      );

      expect(capturedOptions.method, 'PUT');
      expect(capturedOptions.path, ApiConstants.publicBookingStatus('BK-101'));
      expect(capturedOptions.headers['Authorization'], 'Bearer cust-jwt');
      expect(capturedOptions.queryParameters['status'], BookingStatus.cancelled);
      expect(capturedOptions.queryParameters['paidAmount'], 500000);
      expect(capturedOptions.queryParameters['remainingAmount'], 3500000);
      expect(updated.id, 'BK-101');
      expect(updated.isCancelled, isTrue);
      expect(updated.paidAmount, 500000);
      expect(updated.remainingAmount, 3500000);
    });

    test('updateBookingStatus omits optional paidAmount/remainingAmount when null', () async {
      late RequestOptions capturedOptions;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'message': 'Cập nhật trạng thái thành công',
            'data': {
              'id': 'BK-999',
              'customerName': 'NGUYỄN VĂN AN',
              'roomId': '101',
              'checkIn': '2026-12-05',
              'checkOut': '2026-12-06',
              'status': BookingStatus.cancelled,
            },
          });
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      final updated = await repo.updateBookingStatus(
        'BK-999',
        BookingStatus.cancelled,
      );

      expect(capturedOptions.queryParameters, {'status': BookingStatus.cancelled});
      expect(updated.status, BookingStatus.cancelled);
    });
  });
}
