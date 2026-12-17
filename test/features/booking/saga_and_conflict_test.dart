import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_repository.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/models/booking_conflict_model.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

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
  group('Saga, Idempotency & Conflict Repository Contracts', () {
    test('createBooking sends X-Idempotency-Key & simulatePaymentFailure and throws BookingConflictApiException on 409', () async {
      late RequestOptions capturedOptions;

      final conflictClient = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          return _jsonResponse(
            {
              'success': false,
              'message': 'Phòng 101 đã được đặt hoặc giữ chỗ trong khoảng ngày này.',
              'data': {
                'roomId': '101',
                'requestedCheckIn': '2026-12-11',
                'requestedCheckOut': '2026-12-13',
                'conflictingDates': ['2026-12-11', '2026-12-12'],
                'nextAvailableDate': '2026-12-15',
                'alternativeRooms': [
                  {
                    'id': '102',
                    'name': 'Standard Garden',
                    'type': 'Standard',
                    'price': 2400000,
                    'status': RoomStatus.available,
                  },
                ],
              },
            },
            statusCode: 409,
          );
        }),
      );

      final repo = BookingsRepository(dioClient: conflictClient);
      const booking = BookingModel(
        id: 'BK-TRY-1',
        customerName: 'NGUYỄN VĂN AN',
        roomId: '101',
        checkIn: '2026-12-11',
        checkOut: '2026-12-13',
        guestCount: 2,
      );

      BookingConflictApiException? thrown;
      try {
        await repo.createBooking(
          booking,
          idempotencyKey: 'idem-key-123',
          simulatePaymentFailure: true,
        );
      } on BookingConflictApiException catch (e) {
        thrown = e;
      }

      expect(capturedOptions.headers['X-Idempotency-Key'], 'idem-key-123');
      expect(capturedOptions.queryParameters['simulatePaymentFailure'], isTrue);
      expect(thrown, isNotNull);
      expect(
        thrown!.message,
        'Phòng 101 đã được đặt hoặc giữ chỗ trong khoảng ngày này.',
      );
      expect(thrown.conflict?.roomId, '101');
      expect(
        thrown.conflict?.conflictingDates,
        ['2026-12-11', '2026-12-12'],
      );
      expect(thrown.conflict?.nextAvailableDate, '2026-12-15');
      expect(thrown.conflict?.alternativeRooms.single.id, '102');
    });

    test('confirmBookingPayment posts to /public/bookings/{id}/confirm-payment and returns booking + transaction', () async {
      late RequestOptions capturedOptions;
      Map<String, dynamic>? capturedBody;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'cust-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          capturedBody = body;
          return _jsonResponse({
            'success': true,
            'message': 'Đã ghi nhận thanh toán VietQR',
            'data': {
              'booking': {
                'id': 'BK-HOLD-1',
                'customerName': 'NGUYỄN VĂN AN',
                'roomId': '101',
                'checkIn': '2026-12-11',
                'checkOut': '2026-12-13',
                'status': BookingStatus.pendingCheckIn,
                'sagaId': 'SAGA-1',
              },
              'transaction': {
                'id': 'TX-QR-1',
                'bookingId': 'BK-HOLD-1',
                'customerName': 'NGUYỄN VĂN AN',
                'method': 'VietQR',
                'amount': 1350000,
                'status': 'Chờ xác nhận',
              },
            },
          });
        }),
      );

      final repo = BookingsRepository(dioClient: client);
      final result = await repo.confirmBookingPayment('BK-HOLD-1', {
        'method': 'VietQR',
        'amount': 1350000,
      });

      expect(capturedOptions.method, 'POST');
      expect(
        capturedOptions.path,
        ApiConstants.publicBookingConfirmPayment('BK-HOLD-1'),
      );
      expect(capturedBody?['amount'], 1350000);
      expect(result.booking.id, 'BK-HOLD-1');
      expect(result.booking.status, BookingStatus.pendingCheckIn);
      expect(result.transaction?.id, 'TX-QR-1');
    });

    test('SagasRepository.getSagas fetches GET /public/sagas and parses List<BookingSagaModel>', () async {
      late RequestOptions capturedOptions;

      final client = DioClient(
        secureStorage: _MemorySecureStorage(token: 'admin-jwt'),
        httpClientAdapter: _StubAdapter((options, body) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'data': [
              {
                'id': 'SAGA-10',
                'sagaType': 'ONLINE_VIETQR_BOOKING',
                'bookingId': 'BK-10',
                'roomId': '101',
                'checkIn': '2026-12-11',
                'checkOut': '2026-12-13',
                'idempotencyKey': 'idem-10',
                'status': 'COMPLETED',
                'currentStep': 'SYNC_ROOM_STATUS',
                'createdAt': '2026-12-10T08:00:00Z',
                'updatedAt': '2026-12-10T08:00:01Z',
                'steps': [
                  {
                    'stepName': 'LOCK_INVENTORY',
                    'action': 'FORWARD',
                    'status': 'COMPLETED',
                    'detail': 'OK',
                  },
                ],
              },
            ],
          });
        }),
      );

      final repo = SagasRepository(dioClient: client);
      final sagas = await repo.getSagas();

      expect(capturedOptions.method, 'GET');
      expect(capturedOptions.path, ApiConstants.publicSagas);
      expect(sagas, hasLength(1));
      expect(sagas.single.id, 'SAGA-10');
      expect(sagas.single.status, 'COMPLETED');
      expect(sagas.single.steps.single.stepName, 'LOCK_INVENTORY');
    });
  });
}
