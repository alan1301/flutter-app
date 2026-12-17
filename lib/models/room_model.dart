import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/json_helpers.dart';

/// Canonical room status values matching `Room.java` and `RoomModel.js`.
abstract final class RoomStatus {
  static const String available = 'Trống';
  static const String occupied = 'Đang thuê';
  static const String reserved = 'Đã đặt';
  static const String cleaning = 'Đang dọn';
  static const String maintenance = 'Bảo trì';

  static const List<String> all = [
    available,
    occupied,
    reserved,
    cleaning,
    maintenance,
  ];
}

/// Availability states returned by `GET /api/public/rooms/availability`.
abstract final class RoomAvailabilityState {
  static const String available = 'AVAILABLE';
  static const String held = 'HELD';
  static const String booked = 'BOOKED';
  static const String occupied = 'OCCUPIED';
  static const String cleaning = 'CLEANING';
  static const String maintenance = 'MAINTENANCE';
}

/// Contiguous date range summary from `DateRangeSummary.java`.
class DateRangeSummary {
  const DateRangeSummary({
    required this.checkIn,
    required this.checkOut,
    required this.status,
    this.holdExpiresAt,
    this.bookingId,
  });

  factory DateRangeSummary.fromJson(Map<String, dynamic> json) {
    return DateRangeSummary(
      checkIn: JsonHelpers.parseString(json['checkIn']),
      checkOut: JsonHelpers.parseString(json['checkOut']),
      status: JsonHelpers.parseString(json['status']),
      holdExpiresAt: JsonHelpers.parseDateTime(json['holdExpiresAt']),
      bookingId: JsonHelpers.parseNullableString(json['bookingId']),
    );
  }

  final String checkIn;
  final String checkOut;
  final String status;
  final DateTime? holdExpiresAt;
  final String? bookingId;

  Map<String, dynamic> toJson() => {
        'checkIn': checkIn,
        'checkOut': checkOut,
        'status': status,
        'holdExpiresAt': holdExpiresAt?.toUtc().toIso8601String(),
        'bookingId': bookingId,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DateRangeSummary &&
        other.checkIn == checkIn &&
        other.checkOut == checkOut &&
        other.status == status &&
        other.holdExpiresAt == holdExpiresAt &&
        other.bookingId == bookingId;
  }

  @override
  int get hashCode =>
      Object.hash(checkIn, checkOut, status, holdExpiresAt, bookingId);
}

/// Per-room occupancy calendar returned by `GET /api/public/rooms/{id}/calendar`.
class RoomCalendarModel {
  const RoomCalendarModel({
    required this.roomId,
    required this.roomName,
    required this.from,
    required this.to,
    this.bookedDates = const [],
    this.heldDates = const [],
    this.ranges = const [],
  });

  factory RoomCalendarModel.fromJson(Map<String, dynamic> json) {
    final rawRanges = json['ranges'];
    final parsedRanges = <DateRangeSummary>[];
    if (rawRanges is List) {
      for (final item in rawRanges) {
        if (item is Map<String, dynamic>) {
          parsedRanges.add(DateRangeSummary.fromJson(item));
        } else if (item is Map) {
          parsedRanges
              .add(DateRangeSummary.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return RoomCalendarModel(
      roomId: JsonHelpers.parseString(json['roomId']),
      roomName: JsonHelpers.parseString(json['roomName']),
      from: JsonHelpers.parseString(json['from']),
      to: JsonHelpers.parseString(json['to']),
      bookedDates: JsonHelpers.parseStringList(json['bookedDates']),
      heldDates: JsonHelpers.parseStringList(json['heldDates']),
      ranges: List<DateRangeSummary>.unmodifiable(parsedRanges),
    );
  }

  final String roomId;
  final String roomName;
  final String from;
  final String to;
  final List<String> bookedDates;
  final List<String> heldDates;
  final List<DateRangeSummary> ranges;
}

/// Room entity matching `Room.java` and `RoomAvailabilityDto.java`.
class RoomModel {
  const RoomModel({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    this.status = RoomStatus.available,
    this.image,
    this.beds,
    this.view,
    this.size,
    this.maxGuests = 2,
    this.currentGuest,
    this.createdAt,
    this.updatedAt,
    this.availableForRange,
    this.availabilityState,
    this.nights,
    this.estimatedTotal,
    this.conflictRanges = const [],
    this.nextAvailableDate,
    this.holdExpiresAt,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    final rawConflicts = json['conflictRanges'];
    final parsedConflicts = <DateRangeSummary>[];
    if (rawConflicts is List) {
      for (final item in rawConflicts) {
        if (item is Map<String, dynamic>) {
          parsedConflicts.add(DateRangeSummary.fromJson(item));
        } else if (item is Map) {
          parsedConflicts
              .add(DateRangeSummary.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return RoomModel(
      id: JsonHelpers.parseString(json['id']),
      name: JsonHelpers.parseString(json['name']),
      type: JsonHelpers.parseString(json['type']),
      price: JsonHelpers.parseDouble(json['price']),
      status: JsonHelpers.parseString(
        json['status'],
        fallback: RoomStatus.available,
      ),
      image: JsonHelpers.parseNullableString(json['image']),
      beds: JsonHelpers.parseNullableString(json['beds']),
      view: JsonHelpers.parseNullableString(json['view']),
      size: JsonHelpers.parseNullableString(json['size']),
      maxGuests: JsonHelpers.parseInt(json['maxGuests'], fallback: 2),
      currentGuest: JsonHelpers.parseNullableString(json['currentGuest']),
      createdAt: JsonHelpers.parseDateTime(json['createdAt']),
      updatedAt: JsonHelpers.parseDateTime(json['updatedAt']),
      availableForRange: json.containsKey('availableForRange')
          ? JsonHelpers.parseBool(json['availableForRange'])
          : null,
      availabilityState:
          JsonHelpers.parseNullableString(json['availabilityState']),
      nights: JsonHelpers.parseNullableInt(json['nights']),
      estimatedTotal: JsonHelpers.parseNullableDouble(json['estimatedTotal']),
      conflictRanges: List<DateRangeSummary>.unmodifiable(parsedConflicts),
      nextAvailableDate:
          JsonHelpers.parseNullableString(json['nextAvailableDate']),
      holdExpiresAt: JsonHelpers.parseDateTime(json['holdExpiresAt']),
    );
  }

  final String id;
  final String name;
  final String type;
  final double price;
  final String status;
  final String? image;
  final String? beds;
  final String? view;
  final String? size;
  final int maxGuests;
  final String? currentGuest;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Date-range availability fields from `/public/rooms/availability`
  final bool? availableForRange;
  final String? availabilityState;
  final int? nights;
  final double? estimatedTotal;
  final List<DateRangeSummary> conflictRanges;
  final String? nextAvailableDate;
  final DateTime? holdExpiresAt;

  bool get isAvailable => status == RoomStatus.available;
  bool get isOccupied => status == RoomStatus.occupied;
  bool get isReserved => status == RoomStatus.reserved;
  bool get isCleaning => status == RoomStatus.cleaning;
  bool get isMaintenance => status == RoomStatus.maintenance;

  /// Resolved availability state for date-range search, falling back to physical `status`.
  String get effectiveAvailabilityState {
    if (availabilityState != null && availabilityState!.trim().isNotEmpty) {
      return availabilityState!.trim().toUpperCase();
    }
    if (isMaintenance) return RoomAvailabilityState.maintenance;
    if (isOccupied) return RoomAvailabilityState.occupied;
    if (isCleaning) return RoomAvailabilityState.cleaning;
    if (isReserved) return RoomAvailabilityState.booked;
    return RoomAvailabilityState.available;
  }

  bool get isAvailableForSelectedRange {
    if (availableForRange != null) return availableForRange!;
    return effectiveAvailabilityState == RoomAvailabilityState.available;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'price': price,
      'status': status,
      'image': image,
      'beds': beds,
      'view': view,
      'size': size,
      'maxGuests': maxGuests,
      'currentGuest': currentGuest,
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
    };
  }

  RoomModel copyWith({
    String? id,
    String? name,
    String? type,
    double? price,
    String? status,
    String? image,
    String? beds,
    String? view,
    String? size,
    int? maxGuests,
    String? currentGuest,
    bool clearCurrentGuest = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? availableForRange,
    String? availabilityState,
    int? nights,
    double? estimatedTotal,
    List<DateRangeSummary>? conflictRanges,
    String? nextAvailableDate,
    DateTime? holdExpiresAt,
  }) {
    return RoomModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      status: status ?? this.status,
      image: image ?? this.image,
      beds: beds ?? this.beds,
      view: view ?? this.view,
      size: size ?? this.size,
      maxGuests: maxGuests ?? this.maxGuests,
      currentGuest:
          clearCurrentGuest ? null : (currentGuest ?? this.currentGuest),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      availableForRange: availableForRange ?? this.availableForRange,
      availabilityState: availabilityState ?? this.availabilityState,
      nights: nights ?? this.nights,
      estimatedTotal: estimatedTotal ?? this.estimatedTotal,
      conflictRanges: conflictRanges ?? this.conflictRanges,
      nextAvailableDate: nextAvailableDate ?? this.nextAvailableDate,
      holdExpiresAt: holdExpiresAt ?? this.holdExpiresAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RoomModel &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.price == price &&
        other.status == status &&
        other.image == image &&
        other.beds == beds &&
        other.view == view &&
        other.size == size &&
        other.maxGuests == maxGuests &&
        other.currentGuest == currentGuest &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.availableForRange == availableForRange &&
        other.availabilityState == availabilityState &&
        other.nights == nights &&
        other.estimatedTotal == estimatedTotal &&
        listEquals(other.conflictRanges, conflictRanges) &&
        other.nextAvailableDate == nextAvailableDate &&
        other.holdExpiresAt == holdExpiresAt;
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        name,
        type,
        price,
        status,
        image,
        beds,
        view,
        size,
        maxGuests,
        currentGuest,
        createdAt,
        updatedAt,
        availableForRange,
        availabilityState,
        nights,
        estimatedTotal,
        Object.hashAll(conflictRanges),
        nextAvailableDate,
        holdExpiresAt,
      ]);

  @override
  String toString() =>
      'RoomModel(id: $id, name: $name, type: $type, status: $status, availabilityState: $availabilityState, price: $price)';
}
