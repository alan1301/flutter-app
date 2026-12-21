import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/network/dio_client.dart';
import 'package:hotel_mobile_app/core/storage/secure_storage_service.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/features/booking/widgets/room_availability_calendar.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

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
  testWidgets(
    'RoomAvailabilityCalendar highlights conflict dates over selected green',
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
}
