import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/utils/vietqr_helper.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/rooms/create_room_sheet.dart';
import 'package:hotel_mobile_app/features/booking/widgets/room_availability_calendar.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

class _StubRoomsNotifier extends RoomsNotifier {
  _StubRoomsNotifier(this._rooms);
  final List<RoomModel> _rooms;

  @override
  RoomsState build() => RoomsState(
        rooms: _rooms,
        filter: const RoomsFilter(
          checkIn: '2026-12-19',
          checkOut: '2026-12-23',
        ),
        hasLoaded: true,
      );
}

class _StubRoomsRepository extends RoomsRepository {
  _StubRoomsRepository()
      : super(dioClient: DioClient(secureStorage: SecureStorageService()));

  @override
  Future<RoomCalendarModel> getRoomCalendar(
    String roomId, {
    String? from,
    String? to,
  }) async {
    return RoomCalendarModel(
      roomId: roomId,
      roomName: 'Room $roomId',
      from: '2026-12-01',
      to: '2026-12-31',
      bookedDates: const ['2026-12-20'],
      heldDates: const ['2026-12-22'],
    );
  }
}

void main() {
  group('FormValidators (BUG-05)', () {
    test('rejects invalid email/phone/cccd and accepts valid VN values', () {
      expect(FormValidators.validateEmail('a@b'), isNotNull);
      expect(FormValidators.validateEmail('qa@test.vn'), isNull);
      expect(FormValidators.validateEmail('user@sub.domain.co.uk'), isNull);

      expect(FormValidators.validateVnPhone('09abc12345'), isNotNull);
      expect(FormValidators.validateVnPhone('123'), isNotNull);
      expect(FormValidators.validateVnPhone('09123456789012345678'), isNotNull);
      expect(FormValidators.validateVnPhone('0912345678'), isNull);
      expect(FormValidators.validateVnPhone('+84912345678'), isNull);
      expect(FormValidators.validateVnPhone('', required: false), isNull);

      expect(FormValidators.validateCccd('12345'), isNotNull);
      expect(FormValidators.validateCccd('abc123456789'), isNotNull);
      expect(FormValidators.validateCccd('123456789'), isNull);
      expect(FormValidators.validateCccd('079095001234'), isNull);
      expect(FormValidators.validateCccd('', required: false), isNull);
    });
  });

  group('AvatarHelper (BUG-42)', () {
    test('skips [TEST] tags and parentheses when computing initials', () {
      expect(AvatarHelper.getAvatarInitial('[TEST] QA User'), 'Q');
      expect(AvatarHelper.getAvatarInitial('(SysAdmin) Hệ Thống'), 'H');
      expect(AvatarHelper.getAvatarInitial('Hệ Thống Quản Trị (SysAdmin)'), 'H');
      expect(AvatarHelper.getAvatarInitial(''), 'K');
      expect(AvatarHelper.getAvatarInitial('   ', fallback: 'Q'), 'Q');
    });
  });

  group('VietQrHelper.normalizeContent (BUG-35)', () {
    test('removes hyphens and special symbols matching addInfo', () {
      expect(
        VietQrHelper.normalizeContent('DAT COC BK-8B0DE834'),
        'DAT COC BK8B0DE834',
      );
      expect(
        VietQrHelper.normalizeContent('  QUYET  TOAN BK-101!  '),
        'QUYET TOAN BK101',
      );
    });
  });

  group('RolesNotifier protectedSystemRoles (BUG-12)', () {
    test('blocks deleting all 7 system roles', () {
      expect(
        RolesNotifier.protectedSystemRoles,
        containsAll([
          'ROLE_SYSADMIN',
          'ROLE_ADMIN',
          'ROLE_MANAGER',
          'ROLE_RECEPTIONIST',
          'ROLE_CASHIER',
          'ROLE_HOUSEKEEPING',
          'ROLE_USER',
        ]),
      );
    });
  });

  testWidgets(
    'RoomAvailabilityCalendar highlights conflict dates over selected green (BUG-07)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roomsRepositoryProvider.overrideWithValue(_StubRoomsRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: RoomAvailabilityCalendar(
                  roomId: '101',
                  checkIn: '2026-12-19',
                  checkOut: '2026-12-23',
                  minDate: '2026-12-01',
                  onSelectRange: ({required checkIn, required checkOut}) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bookedDayContainer = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('room_calendar_day_2026-12-20')),
          matching: find.byType(Container),
        ),
      );
      final bookedDecor = bookedDayContainer.decoration! as BoxDecoration;
      expect(bookedDecor.color, AppColors.statusOccupiedBg);

      final heldDayContainer = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('room_calendar_day_2026-12-22')),
          matching: find.byType(Container),
        ),
      );
      final heldDecor = heldDayContainer.decoration! as BoxDecoration;
      expect(heldDecor.color, AppColors.statusOccupiedBg);
    },
  );

  testWidgets(
    'CreateRoomSheet supports edit mode & inline duplicate room validation (BUG-11/44)',
    (WidgetTester tester) async {
      const existing = RoomModel(
        id: '101',
        name: 'Deluxe King',
        type: 'Standard',
        price: 1500000,
        beds: '1 King',
        view: 'Ocean',
        size: '42 m²',
      );

      // 1. Create mode rejects duplicate room number inline
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            roomsProvider.overrideWith(() => _StubRoomsNotifier(const [existing])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: CreateRoomSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('create_room_id_field')), '101');
      await tester.enterText(
        find.byKey(const Key('create_room_name_field')),
        'Duplicate Room',
      );
      await tester.enterText(
        find.byKey(const Key('create_room_price_field')),
        '2000000',
      );
      await tester.ensureVisible(find.byKey(const Key('create_room_submit_btn')));
      await tester.tap(find.byKey(const Key('create_room_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Phòng số 101 đã tồn tại.'), findsOneWidget);

      // 2. Edit mode pre-fills fields and disables room ID
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            roomsProvider.overrideWith(() => _StubRoomsNotifier(const [existing])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: CreateRoomSheet(roomToEdit: existing)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chỉnh Sửa Phòng 101'), findsOneWidget);
      final idField = tester.widget<TextFormField>(
        find.byKey(const Key('create_room_id_field')),
      );
      expect(idField.enabled, isFalse);
      expect(find.text('1 King'), findsOneWidget);
      expect(find.text('Ocean'), findsOneWidget);
      expect(find.text('42 m²'), findsOneWidget);
    },
  );
}
