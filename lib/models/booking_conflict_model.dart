import 'package:hotel_mobile_app/models/json_helpers.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Structured HTTP 409 conflict payload containing conflicting dates and alternative rooms.
class BookingConflictPayload {
  const BookingConflictPayload({
    required this.roomId,
    required this.requestedCheckIn,
    required this.requestedCheckOut,
    this.conflictingDates = const [],
    this.nextAvailableDate,
    this.alternativeRooms = const [],
  });

  factory BookingConflictPayload.fromJson(Map<String, dynamic> json) {
    final rawAlternatives = json['alternativeRooms'];
    final alternatives = <RoomModel>[];
    if (rawAlternatives is List) {
      for (final item in rawAlternatives) {
        if (item is Map<String, dynamic>) {
          alternatives.add(RoomModel.fromJson(item));
        } else if (item is Map) {
          alternatives.add(RoomModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return BookingConflictPayload(
      roomId: JsonHelpers.parseString(json['roomId']),
      requestedCheckIn: JsonHelpers.parseString(json['requestedCheckIn']),
      requestedCheckOut: JsonHelpers.parseString(json['requestedCheckOut']),
      conflictingDates: JsonHelpers.parseStringList(json['conflictingDates']),
      nextAvailableDate:
          JsonHelpers.parseNullableString(json['nextAvailableDate']),
      alternativeRooms: List<RoomModel>.unmodifiable(alternatives),
    );
  }

  final String roomId;
  final String requestedCheckIn;
  final String requestedCheckOut;
  final List<String> conflictingDates;
  final String? nextAvailableDate;
  final List<RoomModel> alternativeRooms;
}

/// Exception thrown on HTTP 409 Conflict when room nights are already locked.
class BookingConflictApiException implements Exception {
  const BookingConflictApiException({
    required this.message,
    this.conflict,
  });

  final String message;
  final BookingConflictPayload? conflict;

  @override
  String toString() => 'BookingConflictApiException(message: $message)';
}
