import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/permissions/admin_permissions_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/notifications_sheet.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/screens/booking_flow_screen.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/features/rooms/screens/room_detail_screen.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

class _FakeRoomsRepository extends Fake implements RoomsRepository {
  @override
  Future<RoomCalendarModel> getRoomCalendar(
    String roomId, {
    String? from,
    String? to,
  }) async {
    return RoomCalendarModel(
      roomId: roomId,
      roomName: '',
      from: from ?? '',
      to: to ?? '',
    );
  }
}

class _StubRoomsNotifier extends RoomsNotifier {
  _StubRoomsNotifier(this._initial, {this.onRetry});

  final RoomsState _initial;
  final VoidCallback? onRetry;

  @override
  RoomsState build() => _initial;

  @override
  Future<void> loadRooms({bool force = false}) async {
    if (force) onRetry?.call();
  }
}

class _StubRolesNotifier extends RolesNotifier {
  _StubRolesNotifier(this._initial, {this.onRetry});

  final RolesState _initial;
  final VoidCallback? onRetry;

  @override
  RolesState build() => _initial;

  @override
  Future<void> loadRoles({bool force = false}) async {
    if (force) onRetry?.call();
  }
}

class _StubAdminContextNotifier extends AdminContextNotifier {
  _StubAdminContextNotifier(this._initial);

  final AdminContextState _initial;

  @override
  AdminContextState build() => _initial;
}

class _StubAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState();
}

class _StubNotificationsNotifier extends AdminNotificationsNotifier {
  _StubNotificationsNotifier(this._initial);

  final AdminNotificationsState _initial;

  @override
  AdminNotificationsState build() => _initial;

  @override
  Future<void> start({bool observeLifecycle = true}) async {}

  @override
  void stop({bool disposeSse = false, bool updateState = true}) {}
}

void main() {
  group('DateFormatter', () {
    test('formats ISO dates, ranges, short day/month, and preserves dd/MM/yyyy', () {
      expect(DateFormatter.formatDate('2026-12-21'), '21/12/2026');
      expect(DateFormatter.formatDate('2026-12-21T09:30:00Z'), '21/12/2026');
      expect(DateFormatter.formatDate('21/12/2026'), '21/12/2026');
      expect(DateFormatter.formatDate(''), '—');
      expect(DateFormatter.formatDate(null), '—');
      expect(
        DateFormatter.formatRange('2026-12-21', '2026-12-23'),
        '21/12/2026 → 23/12/2026',
      );
      expect(DateFormatter.formatShortDayMonth('2026-12-15'), '15/12');
    });

    test('converts dd/MM/yyyy back to ISO YYYY-MM-DD and parses flexibly', () {
      expect(DateFormatter.toIsoDate('21/12/2026'), '2026-12-21');
      expect(DateFormatter.toIsoDate('2026-12-21'), '2026-12-21');
      expect(DateFormatter.toIsoDate(''), '');

      final fromVi = DateFormatter.tryParseFlexible('05/03/1995');
      expect(fromVi, DateTime(1995, 3, 5));

      final fromIso = DateFormatter.tryParseFlexible('1995-03-05');
      expect(fromIso, DateTime(1995, 3, 5));
      expect(DateFormatter.tryParseFlexible('31/02/2026'), isNull);
    });

    test('formats DateTime and timestamp strings as dd/MM/yyyy HH:mm', () {
      final dt = DateTime(2026, 12, 21, 14, 5);
      expect(DateFormatter.formatDateTime(dt), '21/12/2026 14:05');
      expect(DateFormatter.formatDateTime(null), '—');
      expect(
        DateFormatter.formatDateTimeString('21/12/2026 14:05'),
        '21/12/2026 14:05',
      );
      expect(DateFormatter.formatDateTimeString('2026-12-21'), '21/12/2026');
    });

    test('computes hotel today in Asia/Ho_Chi_Minh (UTC+7) across UTC day boundary', () {
      // 2026-12-24 19:00 UTC is 2026-12-25 02:00 in Vietnam (UTC+7)
      // while still 2026-12-24 14:00 in New York (UTC-5).
      final boundaryUtc = DateTime.utc(2026, 12, 24, 19, 0);
      expect(DateFormatter.hotelToday(now: boundaryUtc), DateTime(2026, 12, 25));
      expect(DateFormatter.hotelTodayIso(now: boundaryUtc), '2026-12-25');

      final filter = RoomsFilter.initial(now: boundaryUtc);
      expect(filter.checkIn, '2026-12-25');
      expect(filter.checkOut, '2026-12-26');
    });

    test('formats dynamic VietQR hold durations from backend holdExpiresAt', () {
      final base = DateTime.utc(2026, 12, 25, 10, 0, 0);
      expect(
        DateFormatter.formatHoldDuration(
          base.add(const Duration(minutes: 4)),
          now: base,
          isEn: false,
        ),
        '4 phút',
      );
      expect(
        DateFormatter.formatHoldDuration(
          base.add(const Duration(minutes: 10)),
          now: base,
          isEn: true,
        ),
        '10 minutes',
      );
      expect(
        DateFormatter.formatHoldDuration(
          base.add(const Duration(seconds: 30)),
          now: base,
          isEn: false,
        ),
        '30 giây',
      );
      expect(
        DateFormatter.formatHoldDuration(base, now: base, isEn: false),
        isNull,
      );
      expect(
        DateFormatter.formatHoldDuration(null, now: base, isEn: false),
        isNull,
      );
    });
  });

  group('DisplayFormatter', () {
    test('masks 24-hex Mongo ObjectIds into short friendly codes', () {
      const mongoId = '65a1b2c3d4e5f6a7b8c9d0ef';
      expect(DisplayFormatter.isMongoObjectId(mongoId), isTrue);
      expect(DisplayFormatter.isMongoObjectId('BK-1001'), isFalse);
      expect(DisplayFormatter.friendlyCode(mongoId, prefix: 'GD'), 'GD-C9D0EF');
      expect(DisplayFormatter.friendlyCode('BK-1001', prefix: 'BK'), 'BK-1001');
      expect(DisplayFormatter.friendlyCode('', prefix: 'GD'), '—');
    });
  });

  group('ApiException.fromError', () {
    test('preserves ApiException and masks raw arbitrary exceptions', () {
      const apiErr = ApiException(
        message: 'Lỗi nghiệp vụ',
        type: ApiErrorType.badRequest,
      );
      expect(ApiException.fromError(apiErr), same(apiErr));

      final wrapped = ApiException.fromError(
        StateError('SECRET_STACK_DETAIL'),
        fallbackMessage: 'Không thể xử lý yêu cầu.',
      );
      expect(wrapped.message, 'Không thể xử lý yêu cầu.');
      expect(wrapped.message, isNot(contains('SECRET_STACK_DETAIL')));
    });
  });

  group('StatusBadge.fromStatus', () {
    const expectedMap = <String, String>{
      'AVAILABLE': 'Còn trống',
      'OCCUPIED': 'Đang thuê',
      'PENDING': 'Chờ xác nhận',
      'COMPLETED': 'Hoàn tất',
      'AWAITING_PAYMENT': 'Chờ thanh toán',
      'COMPENSATED': 'Đã hoàn tác',
      'FAILED': 'Thất bại',
      'STARTED': 'Đang khởi chạy',
      'CLEANING': 'Đang dọn',
      'MAINTENANCE': 'Bảo trì',
    };

    testWidgets('localizes all English backend status keys into Vietnamese', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Wrap(
              children: expectedMap.keys
                  .map((key) => StatusBadge.fromStatus(key))
                  .toList(),
            ),
          ),
        ),
      );

      for (final entry in expectedMap.entries) {
        expect(find.text(entry.value), findsOneWidget);
        expect(find.text(entry.key), findsNothing);
      }
    });
  });

  group('UX States (TASK-C2)', () {
    testWidgets('RoomDetailScreen shows retry card on deep-link load error', (
      tester,
    ) async {
      var retryCount = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roomsProvider.overrideWith(
              () => _StubRoomsNotifier(
                RoomsState(
                  hasLoaded: true,
                  errorMessage: 'Không thể kết nối máy chủ.',
                  filter: RoomsFilter.initial(),
                ),
                onRetry: () => retryCount++,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RoomDetailScreen(roomId: '999'),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('room_detail_error')), findsOneWidget);
      await tester.tap(find.byKey(const Key('room_detail_retry_btn')));
      await tester.pump();
      expect(retryCount, 1);
    });

    testWidgets('BookingFlowScreen shows error banner when rooms load fails', (
      tester,
    ) async {
      var retryCount = 0;
      const room = RoomModel(
        id: '101',
        name: 'Standard Deluxe',
        type: 'Standard',
        price: 1500000,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_StubAuthNotifier.new),
            roomsRepositoryProvider.overrideWithValue(_FakeRoomsRepository()),
            roomsProvider.overrideWith(
              () => _StubRoomsNotifier(
                RoomsState(
                  rooms: const [room],
                  hasLoaded: true,
                  errorMessage: 'Lỗi tải danh sách phòng.',
                  filter: RoomsFilter.initial(),
                ),
                onRetry: () => retryCount++,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BookingFlowScreen(args: BookingFlowArgs(room: room)),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('booking_flow_rooms_error_banner')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const Key('booking_flow_rooms_banner_retry_btn')),
      );
      await tester.pump();
      expect(retryCount, 1);
    });

    testWidgets('AdminPermissionsScreen renders LuxuryEmptyState when empty', (
      tester,
    ) async {
      var retryCount = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminContextProvider.overrideWith(
              () => _StubAdminContextNotifier(const AdminContextState()),
            ),
            rolesProvider.overrideWith(
              () => _StubRolesNotifier(
                const RolesState(hasLoaded: true),
                onRetry: () => retryCount++,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminPermissionsScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(LuxuryEmptyState), findsOneWidget);
      expect(find.byKey(const Key('admin_permissions_empty')), findsOneWidget);
      await tester.tap(find.text('Tải lại'));
      await tester.pump();
      expect(retryCount, 1);
    });

    testWidgets('AdminNotificationsSheet shows loading indicator while syncing', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminNotificationsProvider.overrideWith(
              () => _StubNotificationsNotifier(
                const AdminNotificationsState(isSyncing: true),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: AdminNotificationsSheet(onNavigateTab: (_) {}),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('notif_loading_indicator')), findsOneWidget);
      expect(find.text('Đang đồng bộ thông báo...'), findsOneWidget);
    });
  });
}
