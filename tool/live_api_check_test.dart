import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/api_constants.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/network/sse_client.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_repository.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_repository.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_repository.dart';
import 'package:hotel_mobile_app/features/auth/auth_repository.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:http/http.dart' as http;

class _InMemoryTokenStorage extends SecureStorageService {
  _InMemoryTokenStorage({this.token});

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

void main() {
  HttpOverrides? previousHttpOverrides;

  setUpAll(() {
    previousHttpOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
  });

  tearDownAll(() {
    HttpOverrides.global = previousHttpOverrides;
  });

  group('Live API Integration (Read-Only, Zero DB Writes)', () {
    test('GET /api/public/rooms returns and parses live rooms cleanly',
        () async {
      final storage = _InMemoryTokenStorage();
      final client = DioClient(secureStorage: storage);
      addTearDown(() => client.dio.close(force: true));

      final repo = RoomsRepository(dioClient: client);
      final rooms = await repo.getRooms();

      expect(rooms, isNotEmpty);
      for (final room in rooms) {
        expect(room.id, isNotEmpty);
        expect(room.name, isNotEmpty);
        expect(room.price, greaterThan(0));
      }
      debugPrint(
        'LIVE_CHECK: GET /public/rooms -> ${rooms.length} rooms parsed cleanly',
      );
    });

    test('Auth & GlobalExceptionHandler return expected 401/400 Vietnamese errors',
        () async {
      final storage = _InMemoryTokenStorage();
      var unauthorizedTriggered = 0;
      final client = DioClient(
        secureStorage: storage,
        onUnauthorized: () {
          unauthorizedTriggered++;
        },
      );
      addTearDown(() => client.dio.close(force: true));

      final authRepo = AuthRepository(dioClient: client);

      // Wrong password for existing account -> 401 localized to Vietnamese
      await expectLater(
        () => authRepo.login(
          usernameOrEmail: 'sysadmin',
          password: '__invalid_password_check__',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having(
                (e) => e.message,
                'message',
                'Tài khoản hoặc mật khẩu không chính xác.',
              ),
        ),
      );

      // Unknown username -> 401 Vietnamese message
      await expectLater(
        () => authRepo.login(
          usernameOrEmail: '__nonexistent_user_check__',
          password: 'password123',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
        ),
      );

      // Empty credentials -> 400 validation error from GlobalExceptionHandler
      await expectLater(
        () => authRepo.login(usernameOrEmail: '', password: ''),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message.isNotEmpty, 'nonEmptyMessage', isTrue),
        ),
      );

      // Public auth endpoints must NOT trigger session-expired callback
      expect(unauthorizedTriggered, 0);
      debugPrint(
        'LIVE_CHECK: Auth 401/400 Vietnamese error mapping verified',
      );
    });

    test(
      'Protected endpoints & RBAC return 401 when unauthenticated and trigger onUnauthorized',
      () async {
        final storage = _InMemoryTokenStorage(token: 'invalid-or-expired-jwt');
        var unauthorizedTriggered = 0;
        final client = DioClient(
          secureStorage: storage,
          onUnauthorized: () {
            unauthorizedTriggered++;
          },
        );
        addTearDown(() => client.dio.close(force: true));

        final authRepo = AuthRepository(dioClient: client);
        final bookingsRepo = BookingsRepository(dioClient: client);
        final txRepo = TransactionsRepository(dioClient: client);
        final staffRepo = StaffRepository(dioClient: client);
        final rolesRepo = RolesRepository(dioClient: client);

        await expectLater(
          authRepo.getMe,
          throwsA(
            isA<ApiException>()
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
          ),
        );
        await expectLater(
          bookingsRepo.getBookings,
          throwsA(
            isA<ApiException>()
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
          ),
        );
        await expectLater(
          txRepo.getTransactions,
          throwsA(
            isA<ApiException>()
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
          ),
        );
        await expectLater(
          staffRepo.getStaff,
          throwsA(
            isA<ApiException>()
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
          ),
        );
        await expectLater(
          rolesRepo.getRoles,
          throwsA(
            isA<ApiException>()
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
          ),
        );
        await expectLater(
          () => client.get<dynamic>(ApiConstants.adminRoles),
          throwsA(
            isA<ApiException>()
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
          ),
        );

        expect(unauthorizedTriggered, 6);
        debugPrint(
          'LIVE_CHECK: All 6 protected/RBAC endpoints enforced HTTP 401',
        );
      },
    );

    test(
      'SSE /api/public/notifications/stream returns 401 without valid JWT and stops cleanly',
      () async {
        final completer = Completer<void>();
        var unauthorizedCalls = 0;
        final sse = SseClient(
          url: ApiConstants.sseNotificationsUrl,
          reconnectDelay: const Duration(milliseconds: 500),
        );
        addTearDown(sse.dispose);

        sse.connect(
          token: 'invalid-or-expired-jwt',
          onEvent: (_) {},
          onUnauthorized: () {
            unauthorizedCalls++;
            if (!completer.isCompleted) {
              completer.complete();
            }
          },
        );

        await completer.future.timeout(const Duration(seconds: 15));
        expect(unauthorizedCalls, 1);
        expect(sse.isConnected, isFalse);
        debugPrint(
          'LIVE_CHECK: SSE endpoint enforced 401 and stopped without reconnect loop',
        );
      },
    );

    test(
      'Optional authenticated read-only check when HOTEL_TEST_USER & HOTEL_TEST_PASS are provided',
      () async {
        final testUser = Platform.environment['HOTEL_TEST_USER']?.trim() ?? '';
        final testPass = Platform.environment['HOTEL_TEST_PASS'] ?? '';
        if (testUser.isEmpty || testPass.isEmpty) {
          debugPrint(
            'LIVE_CHECK: Skipped authenticated read-only check (HOTEL_TEST_USER/HOTEL_TEST_PASS not set)',
          );
          return;
        }

        final storage = _InMemoryTokenStorage();
        final client = DioClient(secureStorage: storage);
        addTearDown(() => client.dio.close(force: true));

        final authRepo = AuthRepository(dioClient: client);
        final loggedIn = await authRepo.login(
          usernameOrEmail: testUser,
          password: testPass,
        );
        expect(loggedIn.token, isNotNull);
        await storage.saveToken(loggedIn.token!);

        final me = await authRepo.getMe();
        expect(me.username, isNotEmpty);

        final bookings =
            await BookingsRepository(dioClient: client).getBookings();
        final txs =
            await TransactionsRepository(dioClient: client).getTransactions();
        final roles = await RolesRepository(dioClient: client).getRoles();
        final staff = await StaffRepository(dioClient: client).getStaff();

        if (me.isSysAdmin ||
            me.roleId == 'ROLE_ADMIN' ||
            me.roles.contains('ROLE_ADMIN')) {
          final adminRolesRes =
              await client.get<dynamic>(ApiConstants.adminRoles);
          expect(adminRolesRes.statusCode, 200);
        }

        final httpClient = http.Client();
        addTearDown(httpClient.close);
        final sseReq = http.Request(
          'GET',
          Uri.parse(ApiConstants.sseNotificationsUrl),
        );
        sseReq.headers['Accept'] = 'text/event-stream';
        sseReq.headers['Authorization'] = 'Bearer ${loggedIn.token!}';
        final sseResp = await httpClient.send(sseReq);
        expect(sseResp.statusCode, 200);

        debugPrint(
          'LIVE_CHECK: Authenticated read-only check OK -> bookings=${bookings.length}, txs=${txs.length}, roles=${roles.length}, staff=${staff.length}',
        );
      },
    );
  });
}
