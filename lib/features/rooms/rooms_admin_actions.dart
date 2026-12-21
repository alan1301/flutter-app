import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_state.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Admin mutation actions mixed into `RoomsNotifier` (CRUD, check-in, housekeeping).
mixin RoomsAdminActionsMixin on Notifier<RoomsState> {
  Future<void> refresh();

  /// Creates or updates a room via `POST /public/rooms` and syncs the catalog.
  Future<RoomModel?> saveRoom(RoomModel room) async {
    state = state.copyWith(
      isMutating: true,
      busyRoomId: room.id,
      clearError: true,
    );
    try {
      final saved = await ref.read(roomsRepositoryProvider).saveRoom(room);
      if (!ref.mounted) return saved;

      final existingIndex = state.rooms.indexWhere((r) => r.id == saved.id);
      final updatedList = existingIndex >= 0
          ? [
              for (var i = 0; i < state.rooms.length; i++)
                if (i == existingIndex) saved else state.rooms[i],
            ]
          : [...state.rooms, saved];
      state = state.copyWith(
        rooms: List<RoomModel>.unmodifiable(updatedList),
        clearError: true,
      );

      await refresh();
      if (!ref.mounted) return saved;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
      );
      return saved;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: AppL10n.tr(
          'Không thể lưu thông tin phòng. Vui lòng thử lại.',
          'Unable to save room details. Please try again.',
        ),
      );
      return null;
    }
  }

  /// Deletes a room by [roomId] via `DELETE /public/rooms/{id}` and syncs the catalog.
  Future<bool> deleteRoom(String roomId) async {
    state = state.copyWith(
      isMutating: true,
      busyRoomId: roomId,
      clearError: true,
    );
    try {
      await ref.read(roomsRepositoryProvider).deleteRoom(roomId);
      if (!ref.mounted) return true;

      final remaining = state.rooms
          .where((r) => r.id != roomId)
          .toList(growable: false);
      state = state.copyWith(
        rooms: List<RoomModel>.unmodifiable(remaining),
        clearError: true,
      );

      await refresh();
      if (!ref.mounted) return true;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
      );
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: AppL10n.tr(
          'Không thể xóa phòng lúc này. Vui lòng thử lại.',
          'Unable to delete this room right now. Please try again.',
        ),
      );
      return false;
    }
  }

  /// Confirms check-in ("Giao Chìa Khóa") for [roomId] or explicit [bookingId].
  /// When [bookingId] is omitted, picks the `Chờ check-in` booking closest to today.
  Future<bool> confirmCheckIn(String roomId, {String? bookingId}) async {
    state = state.copyWith(
      isMutating: true,
      busyRoomId: roomId,
      clearError: true,
    );
    try {
      final bookings = ref.read(bookingsProvider).bookings;
      BookingModel? targetBooking;
      if (bookingId != null && bookingId.trim().isNotEmpty) {
        for (final b in bookings) {
          if (b.id == bookingId) {
            targetBooking = b;
            break;
          }
        }
      } else {
        final todayIso = RoomsFilter.formatIsoDate(DateTime.now());
        final candidates = bookings
            .where((b) =>
                b.roomId == roomId && b.status == BookingStatus.pendingCheckIn)
            .toList()
          ..sort((a, b) {
            final distA = RoomsFilter.daysBetweenIso(todayIso, a.checkIn).abs();
            final distB = RoomsFilter.daysBetweenIso(todayIso, b.checkIn).abs();
            return distA.compareTo(distB);
          });
        if (candidates.isNotEmpty) {
          targetBooking = candidates.first;
        }
      }

      if (targetBooking != null) {
        await ref
            .read(bookingsRepositoryProvider)
            .updateBookingStatus(targetBooking.id, BookingStatus.checkedIn);
        if (!ref.mounted) return true;
        final guestName = targetBooking.customerName;
        state = state.copyWith(
          rooms: List<RoomModel>.unmodifiable([
            for (final r in state.rooms)
              if (r.id == roomId)
                r.copyWith(status: RoomStatus.occupied, currentGuest: guestName)
              else
                r,
          ]),
          clearError: true,
        );
      } else {
        final room = state.findById(roomId);
        if (room == null) {
          if (!ref.mounted) return false;
          state = state.copyWith(
            isMutating: false,
            clearBusyRoomId: true,
            errorMessage: AppL10n.tr(
              'Không tìm thấy phòng $roomId để xác nhận check-in.',
              'Room $roomId was not found for check-in confirmation.',
            ),
          );
          return false;
        }
        final updatedRoom = await ref
            .read(roomsRepositoryProvider)
            .saveRoom(room.copyWith(status: RoomStatus.occupied));
        if (!ref.mounted) return true;
        state = state.copyWith(
          rooms: List<RoomModel>.unmodifiable([
            for (final r in state.rooms)
              if (r.id == roomId) updatedRoom else r,
          ]),
          clearError: true,
        );
      }

      await Future.wait([
        refresh(),
        ref.read(bookingsProvider.notifier).refresh(),
      ]);
      if (!ref.mounted) return true;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
      );
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: AppL10n.tr(
          'Không thể xác nhận check-in lúc này. Vui lòng thử lại.',
          'Unable to confirm check-in right now. Please try again.',
        ),
      );
      return false;
    }
  }

  /// Marks a cleaning room as ready (`Trống` and clears `currentGuest`) via `POST /public/rooms`.
  Future<RoomModel?> completeCleaning(RoomModel room) async {
    state = state.copyWith(
      isMutating: true,
      busyRoomId: room.id,
      clearError: true,
    );
    try {
      final cleaned = room.copyWith(
        status: RoomStatus.available,
        clearCurrentGuest: true,
      );
      final saved = await ref.read(roomsRepositoryProvider).saveRoom(cleaned);
      if (!ref.mounted) return saved;

      state = state.copyWith(
        rooms: List<RoomModel>.unmodifiable([
          for (final r in state.rooms)
            if (r.id == saved.id) saved else r,
        ]),
        clearError: true,
      );

      await refresh();
      if (!ref.mounted) return saved;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
      );
      return saved;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isMutating: false,
        clearBusyRoomId: true,
        errorMessage: AppL10n.tr(
          'Không thể cập nhật trạng thái dọn phòng lúc này. Vui lòng thử lại.',
          'Unable to update housekeeping status right now. Please try again.',
        ),
      );
      return null;
    }
  }
}
