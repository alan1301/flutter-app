import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySecureStorage extends SecureStorageService {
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

List<Map<String, dynamic>> _sampleRoomsJson() => [
      {
        'id': '101',
        'name': 'Deluxe Hướng Phố',
        'type': 'Standard',
        'price': 1500000,
        'status': RoomStatus.available,
        'beds': '1 Giường Queen',
        'size': '32 m²',
        'view': 'Thành phố',
        'maxGuests': 2,
      },
      {
        'id': '202',
        'name': 'Superior Ocean Panorama',
        'type': 'Superior',
        'price': 2400000,
        'status': RoomStatus.occupied,
        'beds': '1 Giường King',
        'size': '42 m²',
        'view': 'Hướng biển',
        'maxGuests': 3,
      },
      {
        'id': '301',
        'name': 'Executive Royal Suite',
        'type': 'Suite',
        'price': 4800000,
        'status': RoomStatus.reserved,
        'beds': '1 Giường King + Sofa',
        'size': '68 m²',
        'view': 'Toàn cảnh vịnh',
        'maxGuests': 4,
      },
      {
        'id': '501',
        'name': 'Presidential Ocean Villa',
        'type': 'Villa',
        'price': 12000000,
        'status': RoomStatus.cleaning,
        'beds': '3 Giường King',
        'size': '180 m²',
        'view': 'Bãi biển riêng',
        'maxGuests': 6,
      },
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RoomsRepository', () {
    test('getRooms works without JWT token (Guest mode) and parses all 4 statuses', () async {
      late RequestOptions capturedOptions;
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': _sampleRoomsJson(),
          });
        }),
      );

      final repo = RoomsRepository(dioClient: client);
      final rooms = await repo.getRooms();

      expect(capturedOptions.method, 'GET');
      expect(capturedOptions.path, ApiConstants.publicRooms);
      expect(capturedOptions.headers.containsKey('Authorization'), isFalse);
      expect(rooms, hasLength(4));
      expect(rooms[0].isAvailable, isTrue);
      expect(rooms[1].isOccupied, isTrue);
      expect(rooms[2].isReserved, isTrue);
      expect(rooms[3].isCleaning, isTrue);
      expect(rooms[3].maxGuests, 6);
    });

    test('getRooms throws ApiException when backend returns success=false', () async {
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options) async {
          return _jsonResponse({
            'success': false,
            'message': 'Hệ thống đang bảo trì',
          });
        }),
      );

      final repo = RoomsRepository(dioClient: client);
      await expectLater(
        repo.getRooms(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Hệ thống đang bảo trì',
          ),
        ),
      );
    });

    test('saveRoom posts RoomModel to /public/rooms and deleteRoom deletes /public/rooms/{id}', () async {
      final requests = <({String method, String path, Object? data})>[];
      final client = DioClient(
        secureStorage: _MemorySecureStorage()..token = 'staff-jwt',
        httpClientAdapter: _StubAdapter((options) async {
          requests.add((
            method: options.method,
            path: options.path,
            data: options.data,
          ));
          if (options.method == 'POST' &&
              options.path == ApiConstants.publicRooms) {
            return _jsonResponse({
              'success': true,
              'message': 'Lưu thông tin phòng thành công',
              'data': options.data,
            });
          }
          if (options.method == 'DELETE' &&
              options.path == ApiConstants.publicRoomById('502')) {
            return _jsonResponse({
              'success': true,
              'message': 'Đã xóa phòng thành công',
              'data': null,
            });
          }
          return _jsonResponse({'success': false, 'message': 'Unexpected'});
        }),
      );

      final repo = RoomsRepository(dioClient: client);
      const room = RoomModel(
        id: '502',
        name: 'Horizon Suite',
        type: 'Suite',
        price: 3800000,
        status: RoomStatus.available,
        maxGuests: 4,
      );

      final saved = await repo.saveRoom(room);
      expect(saved.id, '502');
      expect(saved.name, 'Horizon Suite');
      expect(requests[0].method, 'POST');
      expect(requests[0].path, ApiConstants.publicRooms);

      await repo.deleteRoom('502');
      expect(requests[1].method, 'DELETE');
      expect(requests[1].path, ApiConstants.publicRoomById('502'));
    });

    test('getRoomsAvailability sends checkIn/checkOut/type/guests and parses availability DTO', () async {
      late RequestOptions capturedOptions;
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': '101',
                'name': 'Deluxe Hướng Phố',
                'type': 'Standard',
                'price': 1500000,
                'status': RoomStatus.available,
                'availableForRange': false,
                'availabilityState': RoomAvailabilityState.booked,
                'nights': 2,
                'estimatedTotal': 3000000,
                'nextAvailableDate': '2026-12-15',
                'conflictRanges': [
                  {'checkIn': '2026-12-11', 'checkOut': '2026-12-13'},
                ],
              },
            ],
          });
        }),
      );

      final repo = RoomsRepository(dioClient: client);
      final rooms = await repo.getRoomsAvailability(
        checkIn: '2026-12-11',
        checkOut: '2026-12-13',
        type: 'Suite',
        guests: 2,
      );

      expect(capturedOptions.method, 'GET');
      expect(capturedOptions.path, ApiConstants.publicRoomsAvailability);
      expect(capturedOptions.queryParameters, {
        'checkIn': '2026-12-11',
        'checkOut': '2026-12-13',
        'type': 'Suite',
        'guests': 2,
      });
      expect(rooms, hasLength(1));
      expect(rooms.first.availableForRange, isFalse);
      expect(rooms.first.availabilityState, RoomAvailabilityState.booked);
      expect(rooms.first.nights, 2);
      expect(rooms.first.estimatedTotal, 3000000.0);
      expect(rooms.first.nextAvailableDate, '2026-12-15');
      expect(rooms.first.conflictRanges, hasLength(1));
      expect(rooms.first.conflictRanges.first.checkIn, '2026-12-11');
    });

    test('getRoomCalendar fetches bookedDates and heldDates for month range', () async {
      late RequestOptions capturedOptions;
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options) async {
          capturedOptions = options;
          return _jsonResponse({
            'success': true,
            'data': {
              'roomId': '101',
              'roomName': 'Deluxe Hướng Phố',
              'from': '2026-12-01',
              'to': '2027-01-01',
              'bookedDates': ['2026-12-11', '2026-12-12'],
              'heldDates': ['2026-12-14'],
              'ranges': [
                {
                  'checkIn': '2026-12-11',
                  'checkOut': '2026-12-13',
                  'status': 'BOOKED',
                  'bookingId': 'BK-1',
                },
                {
                  'checkIn': '2026-12-14',
                  'checkOut': '2026-12-15',
                  'status': 'HELD',
                  'bookingId': 'BK-2',
                  'holdExpiresAt': '2026-12-10T10:15:00Z',
                },
              ],
            },
          });
        }),
      );

      final repo = RoomsRepository(dioClient: client);
      final calendar = await repo.getRoomCalendar(
        '101',
        from: '2026-12-01',
        to: '2027-01-01',
      );

      expect(capturedOptions.method, 'GET');
      expect(capturedOptions.path, ApiConstants.publicRoomCalendar('101'));
      expect(
        capturedOptions.queryParameters,
        {'from': '2026-12-01', 'to': '2027-01-01'},
      );
      expect(calendar.roomId, '101');
      expect(calendar.roomName, 'Deluxe Hướng Phố');
      expect(calendar.bookedDates, ['2026-12-11', '2026-12-12']);
      expect(calendar.heldDates, ['2026-12-14']);
      expect(calendar.ranges, hasLength(2));
      expect(calendar.ranges.first.status, 'BOOKED');
      expect(calendar.ranges.last.bookingId, 'BK-2');
    });
  });

  group('RoomsNotifier', () {
    test('loads rooms, filters by type and guests, validates dates, and refreshes', () async {
      var roomsCallCount = 0;
      var availabilityCallCount = 0;
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options) async {
          if (options.path == ApiConstants.publicRoomsAvailability) {
            availabilityCallCount++;
            return _jsonResponse({'success': true, 'data': _sampleRoomsJson()});
          }
          roomsCallCount++;
          final rooms = _sampleRoomsJson();
          if (roomsCallCount >= 2) {
            rooms[0]['status'] = RoomStatus.reserved;
          }
          return _jsonResponse({'success': true, 'data': rooms});
        }),
      );

      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(roomsProvider.notifier);

      await notifier.loadRooms();
      await notifier.loadRooms(); // Skipped because hasLoaded == true
      expect(roomsCallCount, 1);

      var state = container.read(roomsProvider);
      expect(state.hasLoaded, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.rooms, hasLength(4));
      expect(state.filteredRooms, hasLength(4));

      // Filter by roomType chip
      notifier.setRoomType(RoomFilterType.suite);
      state = container.read(roomsProvider);
      expect(state.filteredRooms.map((r) => r.id), ['301']);

      // Apply invalid search dates (checkOut <= checkIn)
      final invalidErr = notifier.applySearch(
        checkIn: '2026-12-10',
        checkOut: '2026-12-10',
        roomType: RoomFilterType.all,
        guests: 4,
      );
      expect(invalidErr, 'Ngày trả phòng phải sau ngày nhận phòng.');
      expect(container.read(roomsProvider).filter.roomType, RoomFilterType.suite);

      // Apply valid search dates + guests >= 4
      final validErr = notifier.applySearch(
        checkIn: '2026-12-10',
        checkOut: '2026-12-13',
        roomType: RoomFilterType.all,
        guests: 4,
      );
      expect(validErr, isNull);
      state = container.read(roomsProvider);
      expect(state.filter.checkIn, '2026-12-10');
      expect(state.filter.checkOut, '2026-12-13');
      expect(state.filteredRooms.map((r) => r.id), ['301', '501']);

      // Reset filters
      notifier.resetFilters();
      expect(container.read(roomsProvider).filteredRooms, hasLength(4));

      // Refresh reloads from server and awaits availability sync
      await notifier.refresh();
      expect(roomsCallCount, 2);
      expect(availabilityCallCount, greaterThanOrEqualTo(1));
      expect(container.read(roomsProvider).rooms.first.status, RoomStatus.reserved);
    });

    test('loadRooms records errorMessage and resets loading on failure', () async {
      final client = DioClient(
        secureStorage: _MemorySecureStorage(),
        httpClientAdapter: _StubAdapter((options) async {
          return _jsonResponse(
            {'success': false, 'message': 'Lỗi máy chủ'},
            statusCode: 500,
          );
        }),
      );

      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      await container.read(roomsProvider.notifier).loadRooms();
      final state = container.read(roomsProvider);
      expect(state.isLoading, isFalse);
      expect(state.hasLoaded, isTrue);
      expect(state.rooms, isEmpty);
      expect(state.errorMessage, 'Lỗi máy chủ');
    });

    test('saveRoom, deleteRoom, confirmCheckIn and completeCleaning sync rooms and bookings', () async {
      final storage = _MemorySecureStorage()..token = 'staff-jwt';
      final roomsDb = List<Map<String, dynamic>>.from(
        _sampleRoomsJson().map((m) => Map<String, dynamic>.from(m)),
      );
      roomsDb[2]['currentGuest'] = 'LÊ VĂN C';
      roomsDb[3]['currentGuest'] = 'TRẦN VĂN D';

      final bookingsDb = [
        {
          'id': 'BK-301',
          'customerName': 'LÊ VĂN C',
          'roomId': '301',
          'roomName': 'Executive Royal Suite',
          'checkIn': '2026-12-01',
          'checkOut': '2026-12-03',
          'nights': 2,
          'totalAmount': 9600000,
          'depositAmount': 4800000,
          'paidAmount': 4800000,
          'remainingAmount': 4800000,
          'status': BookingStatus.pendingCheckIn,
        },
      ];

      final recordedCalls = <String>[];

      final client = DioClient(
        secureStorage: storage,
        httpClientAdapter: _StubAdapter((options) async {
          recordedCalls.add('${options.method} ${options.path}');

          if (options.path == ApiConstants.authMe) {
            return _jsonResponse({
              'success': true,
              'data': {
                'id': 'NV-1',
                'username': 'admin',
                'fullName': 'ADMIN',
                'roleId': 'ROLE_SYSADMIN',
                'roles': ['ROLE_SYSADMIN'],
              },
            });
          }
          if (options.method == 'GET' &&
              options.path == ApiConstants.publicRooms) {
            return _jsonResponse({'success': true, 'data': roomsDb});
          }
          if (options.method == 'POST' &&
              options.path == ApiConstants.publicRooms) {
            final payload = Map<String, dynamic>.from(options.data as Map);
            final idx = roomsDb.indexWhere((r) => r['id'] == payload['id']);
            if (idx >= 0) {
              roomsDb[idx] = payload;
            } else {
              roomsDb.add(payload);
            }
            return _jsonResponse({'success': true, 'data': payload});
          }
          if (options.method == 'DELETE' &&
              options.path.startsWith('${ApiConstants.publicRooms}/')) {
            final id = options.path.split('/').last;
            roomsDb.removeWhere((r) => r['id'] == id);
            return _jsonResponse({'success': true, 'data': null});
          }
          if (options.method == 'GET' &&
              options.path == ApiConstants.publicBookings) {
            return _jsonResponse({'success': true, 'data': bookingsDb});
          }
          if (options.method == 'PUT' &&
              options.path == ApiConstants.publicBookingStatus('BK-301')) {
            expect(
              options.queryParameters['status'],
              BookingStatus.checkedIn,
            );
            bookingsDb[0]['status'] = BookingStatus.checkedIn;
            final roomIdx = roomsDb.indexWhere((r) => r['id'] == '301');
            if (roomIdx >= 0) {
              roomsDb[roomIdx]['status'] = RoomStatus.occupied;
              roomsDb[roomIdx]['currentGuest'] = 'LÊ VĂN C';
            }
            return _jsonResponse({'success': true, 'data': bookingsDb[0]});
          }
          return _jsonResponse({'success': true, 'data': const []});
        }),
      );

      final container = ProviderContainer(
        overrides: [
          secureStorageServiceProvider.overrideWithValue(storage),
          dioClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).initialize();
      await container.read(roomsProvider.notifier).loadRooms();
      await container.read(bookingsProvider.notifier).loadBookings();

      final notifier = container.read(roomsProvider.notifier);

      // 1. saveRoom creates room 601
      const newRoom = RoomModel(
        id: '601',
        name: 'Sky Penthouse',
        type: 'Villa',
        price: 15000000,
      );
      final saved = await notifier.saveRoom(newRoom);
      expect(saved?.id, '601');
      expect(container.read(roomsProvider).findById('601')?.name, 'Sky Penthouse');

      // 2. confirmCheckIn transitions BK-301 & room 301
      final checkedInOk = await notifier.confirmCheckIn('301');
      expect(checkedInOk, isTrue);
      expect(
        recordedCalls,
        contains('PUT ${ApiConstants.publicBookingStatus('BK-301')}'),
      );
      expect(
        container.read(roomsProvider).findById('301')?.status,
        RoomStatus.occupied,
      );
      expect(
        container.read(bookingsProvider).findById('BK-301')?.status,
        BookingStatus.checkedIn,
      );

      // 3. completeCleaning clears currentGuest & sets room 501 to Trống
      final cleaningRoom = container.read(roomsProvider).findById('501')!;
      final cleaned = await notifier.completeCleaning(cleaningRoom);
      expect(cleaned?.status, RoomStatus.available);
      expect(cleaned?.currentGuest, isNull);
      expect(
        container.read(roomsProvider).findById('501')?.currentGuest,
        isNull,
      );

      // 4. deleteRoom removes 601
      final deleted = await notifier.deleteRoom('601');
      expect(deleted, isTrue);
      expect(container.read(roomsProvider).findById('601'), isNull);
    });
  });
}
