import 'dart:math';

import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Arguments passed to `BookingFlowScreen` via `GoRouter.extra`.
class BookingFlowArgs {
  const BookingFlowArgs({
    this.room,
    this.initialCheckIn,
    this.initialCheckOut,
    this.isWalkIn = false,
  });

  final RoomModel? room;
  final String? initialCheckIn;
  final String? initialCheckOut;
  final bool isWalkIn;
}

/// Arguments passed to `CheckoutBillingScreen` via `GoRouter.extra`.
class CheckoutBillingArgs {
  const CheckoutBillingArgs({
    required this.room,
    this.booking,
  });

  final RoomModel room;
  final BookingModel? booking;
}

/// Arguments passed to `VietQrPaymentScreen` before finalizing the pending booking.
class PendingVietQrBooking {
  const PendingVietQrBooking({
    required this.booking,
    required this.room,
  });

  final BookingModel booking;
  final RoomModel room;
}

final Random _secureRandom = Random.secure();

/// Generates a unique uppercase hexadecimal ID with [prefix] (e.g. `BK-A1B2C3D4`).
String generateUniqueBookingCode(String prefix) {
  final buffer = StringBuffer(prefix);
  for (var i = 0; i < 4; i++) {
    final byte = _secureRandom.nextInt(256);
    buffer.write(byte.toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return buffer.toString();
}
