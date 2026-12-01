import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/storage/prefs_service.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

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

Map<String, dynamic> _sampleUserJson() => {
      'id': 'U-10',
      'username': 'an.nguyen@email.com',
      'fullName': 'NGUYỄN VĂN AN',
      'name': 'NGUYỄN VĂN AN',
      'cccd': '079094001234',
      'roleId': 'ROLE_USER',
      'roles': ['ROLE_USER'],
    };

List<Map<String, dynamic>> _sampleBookingsJson({bool bk1Cancelled = false}) => [
      {
        'id': 'BK-1',
        'userId': 'U-10',
        'username': 'other-username',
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
        'status': bk1Cancelled
            ? BookingStatus.cancelled
            : BookingStatus.pendingCheckIn,
      },
      {
        'id': 'BK-2',
        'userId': 'OTHER-ID',
        'username': 'AN.NGUYEN@EMAIL.COM',
        'customerName': 'NGUYỄN VĂN AN',
        'roomId': '202',
        'roomName': 'Superior Sea',
        'checkIn': '2026-12-10',
        'checkOut': '2026-12-12',
        'nights': 2,
        'totalAmount': 6000000,
        'depositAmount': 3000000,
        'paidAmount': 3000000,
        'remainingAmount': 3000000,
        'status': BookingStatus.checkedIn,
      },
      {
        'id': 'BK-3',
        'userId': null,
        'username': null,
        'cccd': '079094001234',
        'customerName': 'NGUYỄN VĂN AN',
        'roomId': '301',
        'roomName': 'Executive Suite',
        'checkIn': '2026-11-01',
        'checkOut': '2026-11-02',
        'nights': 1,
        'totalAmount': 5000000,
        'depositAmount': 2500000,
        'paidAmount': 5000000,
        'remainingAmount': 0,
        'status': BookingStatus.completed,
      },
      {
        'id': 'BK-OTHER',
        'userId': 'U-999',
        'username': 'stranger@email.com',
        'cccd': '001122334455',
        'customerName': 'TRẦN BÌNH',
        'roomId': '501',
        'checkIn': '2026-12-15',
        'checkOut': '2026-12-16',
        'status': BookingStatus.pendingCheckIn,
      },
    ];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BookingsNotifier', () {
    test('skips loading in Guest mode and keeps myBookings empty', () async {
      var bookingsCalls = 0;
      final storage = _MemorySecureStorage();
      final client = DioClient(
        secureStorage: storage,
        httpClientAdapter: _StubAdapter((options) async {
          if (options.path == ApiConstants.publicBookings) {
            bookingsCalls++;
          }
          return _jsonResponse({'success': true, 'data': []});
        }),
      );

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(PrefsService()),
          dioClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      await container.read(bookingsProvider.notifier).loadBookings();

      expect(bookingsCalls, 0);
      expect(container.read(myBookingsProvider), isEmpty);
      expect(container.read(bookingsProvider).hasLoaded, isFalse);
    });

    test(
      'loads bookings, filters myBookings by userId/username/cccd, filters by status, cancels booking & refreshes rooms + bookings',
      () async {
        final storage = _MemorySecureStorage(token: 'cust-jwt');
        var bk1Cancelled = false;
        var bookingsFetchCount = 0;
        var roomsRefreshCount = 0;
        var cancelQueryStatus = '';

        final client = DioClient(
          secureStorage: storage,
          httpClientAdapter: _StubAdapter((options) async {
            if (options.path == ApiConstants.authMe) {
              return _jsonResponse({'success': true, 'data': _sampleUserJson()});
            }
            if (options.path == ApiConstants.publicRooms) {
              roomsRefreshCount++;
              return _jsonResponse({
                'success': true,
                'data': [
                  {
                    'id': '101',
                    'name': 'Deluxe Ocean',
                    'type': 'Standard',
                    'price': 2000000,
                    'status': bk1Cancelled
                        ? RoomStatus.available
                        : RoomStatus.reserved,
                  },
                ],
              });
            }
            if (options.path == ApiConstants.publicBookings &&
                options.method == 'GET') {
              bookingsFetchCount++;
              return _jsonResponse({
                'success': true,
                'data': _sampleBookingsJson(bk1Cancelled: bk1Cancelled),
              });
            }
            if (options.path == ApiConstants.publicBookingStatus('BK-1') &&
                options.method == 'PUT') {
              cancelQueryStatus =
                  options.queryParameters['status']?.toString() ?? '';
              bk1Cancelled = true;
              final updated = _sampleBookingsJson(bk1Cancelled: true).first;
              return _jsonResponse({
                'success': true,
                'message': 'Cập nhật trạng thái thành công',
                'data': updated,
              });
            }
            return _jsonResponse({'success': true, 'data': {}});
          }),
        );

        final container = ProviderContainer(
          overrides: [
            secureStorageServiceProvider.overrideWithValue(storage),
            prefsServiceProvider.overrideWithValue(PrefsService()),
            dioClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await container.read(authProvider.notifier).initialize();
        await container.read(roomsProvider.notifier).loadRooms();
        expect(container.read(roomsProvider).rooms.first.status, RoomStatus.reserved);

        final notifier = container.read(bookingsProvider.notifier);
        await notifier.loadBookings();
        await notifier.loadBookings(); // Deduplicated because hasLoaded == true
        expect(bookingsFetchCount, 1);

        // Matches BK-1 (userId), BK-2 (case-insensitive username), BK-3 (cccd); excludes BK-OTHER
        final mine = container.read(myBookingsProvider);
        expect(mine.map((b) => b.id), ['BK-1', 'BK-2', 'BK-3']);

        // Status chip filtering
        notifier.setStatusFilter(BookingFilterStatus.pendingCheckIn);
        expect(
          container.read(filteredMyBookingsProvider).map((b) => b.id),
          ['BK-1'],
        );

        notifier.setStatusFilter(BookingFilterStatus.checkedIn);
        expect(
          container.read(filteredMyBookingsProvider).map((b) => b.id),
          ['BK-2'],
        );

        notifier.setStatusFilter(BookingFilterStatus.completed);
        expect(
          container.read(filteredMyBookingsProvider).map((b) => b.id),
          ['BK-3'],
        );

        notifier.resetFilter();
        expect(container.read(filteredMyBookingsProvider), hasLength(3));

        // Cancel BK-1 -> sends PUT status=Đã hủy -> refreshes both bookingsProvider and roomsProvider
        final cancelled = await notifier.cancelMyBooking('BK-1');
        expect(cancelled, isNotNull);
        expect(cancelled!.status, BookingStatus.cancelled);
        expect(cancelQueryStatus, BookingStatus.cancelled);
        expect(bookingsFetchCount, 2);
        expect(roomsRefreshCount, 2);
        expect(
          container.read(bookingsProvider).findById('BK-1')?.status,
          BookingStatus.cancelled,
        );
        expect(
          container.read(roomsProvider).rooms.first.status,
          RoomStatus.available,
        );

        // Filter cancelled now finds BK-1
        notifier.setStatusFilter(BookingFilterStatus.cancelled);
        expect(
          container.read(filteredMyBookingsProvider).map((b) => b.id),
          ['BK-1'],
        );

        // Logout clears bookings state
        await container.read(authProvider.notifier).logout();
        expect(container.read(myBookingsProvider), isEmpty);
        expect(container.read(bookingsProvider).hasLoaded, isFalse);
      },
    );

    test('cancelMyBooking sets errorMessage and returns null on API failure', () async {
      final storage = _MemorySecureStorage(token: 'cust-jwt');
      final client = DioClient(
        secureStorage: storage,
        httpClientAdapter: _StubAdapter((options) async {
          if (options.path == ApiConstants.authMe) {
            return _jsonResponse({'success': true, 'data': _sampleUserJson()});
          }
          if (options.path == ApiConstants.publicBookings &&
              options.method == 'GET') {
            return _jsonResponse({
              'success': true,
              'data': _sampleBookingsJson(),
            });
          }
          if (options.path == ApiConstants.publicBookingStatus('BK-1')) {
            return _jsonResponse(
              {
                'success': false,
                'message': 'Không thể hủy đơn đã check-in.',
              },
              statusCode: 400,
            );
          }
          return _jsonResponse({'success': true, 'data': {}});
        }),
      );

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          prefsServiceProvider.overrideWithValue(PrefsService()),
          dioClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      await container.read(bookingsProvider.notifier).loadBookings();

      final result =
          await container.read(bookingsProvider.notifier).cancelMyBooking('BK-1');
      expect(result, isNull);
      final state = container.read(bookingsProvider);
      expect(state.isUpdating, isFalse);
      expect(state.cancellingBookingId, isNull);
      expect(state.errorMessage, 'Không thể hủy đơn đã check-in.');
    });
  });
}
