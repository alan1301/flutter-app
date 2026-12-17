import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Canonical room category filter keys matching `HeroView.jsx` and `LandingRoomsView.jsx`.
abstract final class RoomFilterType {
  static const String all = 'ALL';
  static const String standard = 'Standard';
  static const String superior = 'Superior';
  static const String suite = 'Suite';
  static const String villa = 'Villa';

  static const List<String> chips = [
    all,
    standard,
    superior,
    suite,
    villa,
  ];
}

/// Search and filter criteria for exploring available hotel rooms.
@immutable
class RoomsFilter {
  const RoomsFilter({
    this.roomType = RoomFilterType.all,
    required this.checkIn,
    required this.checkOut,
    this.guests = 2,
    this.isGuestFilterActive = false,
  });

  factory RoomsFilter.initial({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final tomorrow = today.add(const Duration(days: 1));
    return RoomsFilter(
      roomType: RoomFilterType.all,
      checkIn: formatIsoDate(today),
      checkOut: formatIsoDate(tomorrow),
      guests: 2,
      isGuestFilterActive: false,
    );
  }

  final String roomType;
  final String checkIn;
  final String checkOut;
  final int guests;
  final bool isGuestFilterActive;

  /// Formats a [DateTime] into ISO `YYYY-MM-DD`.
  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Adds [days] calendar days to ISO `YYYY-MM-DD` date string without timezone drift.
  static String addDaysToIso(String isoDate, int days) {
    final parsed = DateTime.tryParse(isoDate.trim());
    if (parsed == null) return isoDate;
    final shifted = DateTime.utc(parsed.year, parsed.month, parsed.day)
        .add(Duration(days: days));
    return formatIsoDate(shifted);
  }

  /// Computes UTC day difference between two ISO `YYYY-MM-DD` dates.
  static int daysBetweenIso(String checkIn, String checkOut) {
    final parsedIn = DateTime.tryParse(checkIn.trim());
    final parsedOut = DateTime.tryParse(checkOut.trim());
    if (parsedIn == null || parsedOut == null) return 0;
    final inUtc = DateTime.utc(parsedIn.year, parsedIn.month, parsedIn.day);
    final outUtc = DateTime.utc(parsedOut.year, parsedOut.month, parsedOut.day);
    return outUtc.difference(inUtc).inDays;
  }

  /// Validates that both dates parse cleanly and `checkOut > checkIn`.
  static bool isValidDateRange(String checkIn, String checkOut) {
    return daysBetweenIso(checkIn, checkOut) > 0;
  }

  RoomsFilter copyWith({
    String? roomType,
    String? checkIn,
    String? checkOut,
    int? guests,
    bool? isGuestFilterActive,
  }) {
    return RoomsFilter(
      roomType: roomType ?? this.roomType,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      guests: guests ?? this.guests,
      isGuestFilterActive: isGuestFilterActive ?? this.isGuestFilterActive,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoomsFilter &&
        other.roomType == roomType &&
        other.checkIn == checkIn &&
        other.checkOut == checkOut &&
        other.guests == guests &&
        other.isGuestFilterActive == isGuestFilterActive;
  }

  @override
  int get hashCode =>
      Object.hash(roomType, checkIn, checkOut, guests, isGuestFilterActive);
}

/// Immutable state holding fetched rooms, date-range availability, active filters, and flags.
@immutable
class RoomsState {
  const RoomsState({
    this.rooms = const [],
    this.availabilityRooms = const [],
    this.hasAvailabilityFromApi = false,
    this.isLoadingAvailability = false,
    required this.filter,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isMutating = false,
    this.busyRoomId,
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<RoomModel> rooms;
  final List<RoomModel> availabilityRooms;
  final bool hasAvailabilityFromApi;
  final bool isLoadingAvailability;
  final RoomsFilter filter;
  final bool isLoading;
  final bool isRefreshing;
  final bool isMutating;
  final String? busyRoomId;
  final bool hasLoaded;
  final String? errorMessage;

  /// Active catalog shown to customers: availability DTOs when available, else base rooms.
  List<RoomModel> get displayRooms =>
      hasAvailabilityFromApi ? availabilityRooms : rooms;

  /// Rooms filtered by [RoomsFilter.roomType] and, when active, minimum guest capacity.
  List<RoomModel> get filteredRooms {
    final targetType = filter.roomType.trim().toLowerCase();
    return displayRooms.where((room) {
      final matchesType = targetType == RoomFilterType.all.toLowerCase() ||
          room.type.trim().toLowerCase() == targetType;
      if (!matchesType) return false;
      if (filter.isGuestFilterActive && room.maxGuests < filter.guests) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Looks up a room by [roomId] across [rooms] or [availabilityRooms].
  RoomModel? findById(String roomId) {
    for (final room in rooms) {
      if (room.id == roomId) return room;
    }
    for (final room in availabilityRooms) {
      if (room.id == roomId) return room;
    }
    return null;
  }

  /// Looks up a customer-facing room prioritizing [displayRooms] (`availabilityRooms`) then [rooms].
  RoomModel? findDisplayRoomById(String roomId) {
    for (final room in displayRooms) {
      if (room.id == roomId) return room;
    }
    for (final room in rooms) {
      if (room.id == roomId) return room;
    }
    return null;
  }

  RoomsState copyWith({
    List<RoomModel>? rooms,
    List<RoomModel>? availabilityRooms,
    bool? hasAvailabilityFromApi,
    bool? isLoadingAvailability,
    RoomsFilter? filter,
    bool? isLoading,
    bool? isRefreshing,
    bool? isMutating,
    String? busyRoomId,
    bool clearBusyRoomId = false,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RoomsState(
      rooms: rooms ?? this.rooms,
      availabilityRooms: availabilityRooms ?? this.availabilityRooms,
      hasAvailabilityFromApi:
          hasAvailabilityFromApi ?? this.hasAvailabilityFromApi,
      isLoadingAvailability:
          isLoadingAvailability ?? this.isLoadingAvailability,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isMutating: isMutating ?? this.isMutating,
      busyRoomId: clearBusyRoomId ? null : (busyRoomId ?? this.busyRoomId),
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoomsState &&
        listEquals(other.rooms, rooms) &&
        listEquals(other.availabilityRooms, availabilityRooms) &&
        other.hasAvailabilityFromApi == hasAvailabilityFromApi &&
        other.isLoadingAvailability == isLoadingAvailability &&
        other.filter == filter &&
        other.isLoading == isLoading &&
        other.isRefreshing == isRefreshing &&
        other.isMutating == isMutating &&
        other.busyRoomId == busyRoomId &&
        other.hasLoaded == hasLoaded &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(rooms),
        Object.hashAll(availabilityRooms),
        hasAvailabilityFromApi,
        isLoadingAvailability,
        filter,
        isLoading,
        isRefreshing,
        isMutating,
        busyRoomId,
        hasLoaded,
        errorMessage,
      );
}

/// Riverpod notifier managing room catalog, date-range availability, and search filtering.
class RoomsNotifier extends Notifier<RoomsState> {
  Future<void>? _loadFuture;
  int _availabilitySeq = 0;

  @override
  RoomsState build() => RoomsState(filter: RoomsFilter.initial());

  /// Loads rooms from `GET /public/rooms`, skipping duplicate loads unless [force] is true.
  Future<void> loadRooms({bool force = false}) {
    if (!force) {
      if (state.hasLoaded) return Future.value();
      if (_loadFuture != null) return _loadFuture!;
    }
    final future = _performLoad();
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  Future<void> _performLoad() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final fetched = await ref.read(roomsRepositoryProvider).getRooms();
      if (!ref.mounted) return;
      state = state.copyWith(
        rooms: List<RoomModel>.unmodifiable(fetched),
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
      unawaited(loadAvailability());
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: 'Không thể tải danh sách phòng. Vui lòng thử lại.',
      );
    }
  }

  /// Loads date-range availability via `GET /public/rooms/availability` with stale-response guard.
  /// Always queries `type=ALL` so client-side room category chips filter instantaneously.
  Future<void> loadAvailability({
    String? checkIn,
    String? checkOut,
    int? guests,
  }) async {
    final targetIn = (checkIn ?? state.filter.checkIn).trim();
    final targetOut = (checkOut ?? state.filter.checkOut).trim();
    if (!RoomsFilter.isValidDateRange(targetIn, targetOut)) return;

    final targetGuests = guests ??
        (state.filter.isGuestFilterActive ? state.filter.guests : null);

    final reqId = ++_availabilitySeq;
    state = state.copyWith(isLoadingAvailability: true);
    try {
      final fetched =
          await ref.read(roomsRepositoryProvider).getRoomsAvailability(
                checkIn: targetIn,
                checkOut: targetOut,
                type: RoomFilterType.all,
                guests: targetGuests,
              );
      if (!ref.mounted || reqId != _availabilitySeq) return;
      state = state.copyWith(
        availabilityRooms: List<RoomModel>.unmodifiable(fetched),
        hasAvailabilityFromApi: true,
        isLoadingAvailability: false,
      );
    } catch (_) {
      if (!ref.mounted || reqId != _availabilitySeq) return;
      // Gracefully fall back to base room catalog without surfacing transient availability error.
      state = state.copyWith(
        isLoadingAvailability: false,
      );
    }
  }

  /// Pull-to-refresh or post-booking refresh of room catalog and availability.
  Future<void> refresh() async {
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final fetched = await ref.read(roomsRepositoryProvider).getRooms();
      if (!ref.mounted) return;
      state = state.copyWith(
        rooms: List<RoomModel>.unmodifiable(fetched),
        isRefreshing: false,
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
      await loadAvailability();
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isRefreshing: false,
        isLoading: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isRefreshing: false,
        isLoading: false,
        hasLoaded: true,
        errorMessage: 'Không thể làm mới danh sách phòng lúc này.',
      );
    }
  }

  void setRoomType(String type) {
    state = state.copyWith(
      filter: state.filter.copyWith(roomType: type),
    );
  }

  void setCheckIn(String checkIn) {
    state = state.copyWith(
      filter: state.filter.copyWith(checkIn: checkIn),
    );
    if (RoomsFilter.isValidDateRange(checkIn, state.filter.checkOut)) {
      unawaited(loadAvailability(checkIn: checkIn));
    }
  }

  void setCheckOut(String checkOut) {
    state = state.copyWith(
      filter: state.filter.copyWith(checkOut: checkOut),
    );
    if (RoomsFilter.isValidDateRange(state.filter.checkIn, checkOut)) {
      unawaited(loadAvailability(checkOut: checkOut));
    }
  }

  void setGuests(int guests) {
    final validGuests = guests > 0 ? guests : 1;
    state = state.copyWith(
      filter: state.filter.copyWith(
        guests: validGuests,
        isGuestFilterActive: true,
      ),
    );
    unawaited(loadAvailability(guests: validGuests));
  }

  void resetFilters() {
    final initial = RoomsFilter.initial();
    state = state.copyWith(filter: initial);
    unawaited(
      loadAvailability(
        checkIn: initial.checkIn,
        checkOut: initial.checkOut,
      ),
    );
  }

  /// Validates [checkOut] > [checkIn], applies search parameters, and fetches availability.
  /// Returns an error message when dates are invalid, or `null` on success.
  String? applySearch({
    required String checkIn,
    required String checkOut,
    required String roomType,
    required int guests,
  }) {
    if (!RoomsFilter.isValidDateRange(checkIn, checkOut)) {
      return 'Ngày trả phòng phải sau ngày nhận phòng.';
    }
    final validGuests = guests > 0 ? guests : 1;
    final cleanIn = checkIn.trim();
    final cleanOut = checkOut.trim();
    state = state.copyWith(
      filter: state.filter.copyWith(
        checkIn: cleanIn,
        checkOut: cleanOut,
        roomType: roomType,
        guests: validGuests,
        isGuestFilterActive: true,
      ),
    );
    unawaited(
      loadAvailability(
        checkIn: cleanIn,
        checkOut: cleanOut,
        guests: validGuests,
      ),
    );
    return null;
  }

  /// Applies a suggested available start date while preserving stay [nights].
  Future<void> applySuggestedDates(String nextCheckIn, {int nights = 1}) async {
    final effectiveNights = nights > 0 ? nights : 1;
    final nextCheckOut = RoomsFilter.addDaysToIso(nextCheckIn, effectiveNights);
    state = state.copyWith(
      filter: state.filter.copyWith(
        checkIn: nextCheckIn.trim(),
        checkOut: nextCheckOut,
      ),
    );
    await loadAvailability(checkIn: nextCheckIn.trim(), checkOut: nextCheckOut);
  }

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
        errorMessage: 'Không thể lưu thông tin phòng. Vui lòng thử lại.',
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
        errorMessage: 'Không thể xóa phòng lúc này. Vui lòng thử lại.',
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
            errorMessage: 'Không tìm thấy phòng $roomId để xác nhận check-in.',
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
        errorMessage: 'Không thể xác nhận check-in lúc này. Vui lòng thử lại.',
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
        errorMessage:
            'Không thể cập nhật trạng thái dọn phòng lúc này. Vui lòng thử lại.',
      );
      return null;
    }
  }
}

/// Primary rooms catalog state provider.
final roomsProvider = NotifierProvider<RoomsNotifier, RoomsState>(
  RoomsNotifier.new,
);
