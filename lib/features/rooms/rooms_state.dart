import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Canonical room category filter keys.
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
