import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/features/admin/rooms/create_room_sheet.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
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

void main() {
  testWidgets(
    'CreateRoomSheet supports edit mode & inline duplicate room validation',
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

      // Create mode rejects duplicate room number inline.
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

      // Edit mode pre-fills fields and disables room ID.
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
