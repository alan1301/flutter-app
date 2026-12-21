import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Filter status keys for the customer "Đơn của tôi" tab.
abstract final class BookingFilterStatus {
  static const String all = 'ALL';
  static const String holding = BookingStatus.holding;
  static const String pendingCheckIn = BookingStatus.pendingCheckIn;
  static const String checkedIn = BookingStatus.checkedIn;
  static const String completed = BookingStatus.completed;
  static const String expiredHold = BookingStatus.expiredHold;
  static const String cancelled = BookingStatus.cancelled;

  static const List<String> chips = [
    all,
    holding,
    pendingCheckIn,
    checkedIn,
    completed,
    expiredHold,
    cancelled,
  ];
}

/// Checks whether [booking] belongs to [user] by `userId`, case-insensitive `username`, or `cccd`.
bool isBookingOwnedByUser(BookingModel booking, UserModel? user) {
  if (user == null) return false;

  final bookingUserId = booking.userId?.trim();
  final userId = user.id.trim();
  if (bookingUserId != null &&
      bookingUserId.isNotEmpty &&
      userId.isNotEmpty &&
      bookingUserId == userId) {
    return true;
  }

  final bookingUsername = booking.username?.trim().toLowerCase();
  final userUsername = user.username.trim().toLowerCase();
  if (bookingUsername != null &&
      bookingUsername.isNotEmpty &&
      userUsername.isNotEmpty &&
      bookingUsername == userUsername) {
    return true;
  }

  final bookingCccd = booking.cccd?.trim();
  final userCccd = user.cccd?.trim();
  if (bookingCccd != null &&
      bookingCccd.isNotEmpty &&
      userCccd != null &&
      userCccd.isNotEmpty &&
      bookingCccd == userCccd) {
    return true;
  }

  return false;
}

/// Immutable Riverpod state for fetched bookings, active status filter, and mutation flags.
@immutable
class BookingsState {
  const BookingsState({
    this.bookings = const [],
    this.selectedStatusFilter = BookingFilterStatus.all,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isUpdating = false,
    this.cancellingBookingId,
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<BookingModel> bookings;
  final String selectedStatusFilter;
  final bool isLoading;
  final bool isRefreshing;
  final bool isUpdating;
  final String? cancellingBookingId;
  final bool hasLoaded;
  final String? errorMessage;

  /// Returns bookings belonging to [user].
  List<BookingModel> myBookingsFor(UserModel? user) {
    if (user == null) return const [];
    return bookings
        .where((booking) => isBookingOwnedByUser(booking, user))
        .toList(growable: false);
  }

  /// Returns bookings belonging to [user] filtered by [selectedStatusFilter].
  List<BookingModel> filteredMyBookingsFor(UserModel? user) {
    final mine = myBookingsFor(user);
    if (selectedStatusFilter == BookingFilterStatus.all) {
      return mine;
    }
    return mine
        .where((booking) => booking.status == selectedStatusFilter)
        .toList(growable: false);
  }

  /// Looks up a booking by [bookingId], or returns `null` if not found.
  BookingModel? findById(String bookingId) {
    for (final booking in bookings) {
      if (booking.id == bookingId) return booking;
    }
    return null;
  }

  BookingsState copyWith({
    List<BookingModel>? bookings,
    String? selectedStatusFilter,
    bool? isLoading,
    bool? isRefreshing,
    bool? isUpdating,
    String? cancellingBookingId,
    bool clearCancellingId = false,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BookingsState(
      bookings: bookings ?? this.bookings,
      selectedStatusFilter: selectedStatusFilter ?? this.selectedStatusFilter,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isUpdating: isUpdating ?? this.isUpdating,
      cancellingBookingId: clearCancellingId
          ? null
          : (cancellingBookingId ?? this.cancellingBookingId),
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookingsState &&
        listEquals(other.bookings, bookings) &&
        other.selectedStatusFilter == selectedStatusFilter &&
        other.isLoading == isLoading &&
        other.isRefreshing == isRefreshing &&
        other.isUpdating == isUpdating &&
        other.cancellingBookingId == cancellingBookingId &&
        other.hasLoaded == hasLoaded &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(bookings),
        selectedStatusFilter,
        isLoading,
        isRefreshing,
        isUpdating,
        cancellingBookingId,
        hasLoaded,
        errorMessage,
      );
}
