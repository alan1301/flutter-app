import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/data/admin_transactions_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';
import 'package:intl/intl.dart';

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
///
/// Mirrors `MyBookingsModal` in `project_fe/src/views/modals/ModalsView.jsx`
/// and `isBookingOwnedBy` in `PublicApiController.java`.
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

/// Riverpod notifier managing customer bookings fetch, status filtering, and self-cancellation.
class BookingsNotifier extends Notifier<BookingsState> {
  Future<void>? _loadFuture;

  @override
  BookingsState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated || previous?.user?.id != next.user?.id) {
        _loadFuture = null;
        state = const BookingsState();
      }
    });
    return const BookingsState();
  }

  /// Loads bookings via `GET /public/bookings`, skipping duplicates unless [force] is true.
  Future<void> loadBookings({bool force = false}) {
    if (!ref.read(authProvider).isAuthenticated) {
      _loadFuture = null;
      state = const BookingsState();
      return Future.value();
    }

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
      final fetched = await ref.read(bookingsRepositoryProvider).getBookings();
      if (!ref.mounted) return;
      state = state.copyWith(
        bookings: List<BookingModel>.unmodifiable(fetched),
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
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
        errorMessage: 'Không thể tải danh sách đơn đặt phòng. Vui lòng thử lại.',
      );
    }
  }

  /// Pull-to-refresh or post-mutation reload of bookings.
  Future<void> refresh() async {
    if (!ref.read(authProvider).isAuthenticated) {
      _loadFuture = null;
      state = const BookingsState();
      return;
    }

    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final fetched = await ref.read(bookingsRepositoryProvider).getBookings();
      if (!ref.mounted) return;
      state = state.copyWith(
        bookings: List<BookingModel>.unmodifiable(fetched),
        isRefreshing: false,
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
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
        errorMessage: 'Không thể làm mới danh sách đơn đặt phòng lúc này.',
      );
    }
  }

  void setStatusFilter(String status) {
    if (state.selectedStatusFilter == status) return;
    state = state.copyWith(selectedStatusFilter: status);
  }

  void resetFilter() {
    if (state.selectedStatusFilter == BookingFilterStatus.all) return;
    state = state.copyWith(selectedStatusFilter: BookingFilterStatus.all);
  }

  /// Cancels the booking with status `Đã hủy`, then refreshes both bookings & rooms catalogs.
  Future<BookingModel?> cancelMyBooking(String bookingId) async {
    state = state.copyWith(
      isUpdating: true,
      cancellingBookingId: bookingId,
      clearError: true,
    );

    try {
      final updated = await ref
          .read(bookingsRepositoryProvider)
          .updateBookingStatus(bookingId, BookingStatus.cancelled);
      if (!ref.mounted) return updated;

      final replaced = [
        for (final item in state.bookings)
          if (item.id == updated.id) updated else item,
      ];
      state = state.copyWith(
        bookings: List<BookingModel>.unmodifiable(replaced),
        clearError: true,
      );

      final hasAdminAccess = ref.read(authProvider).hasAdminAccess;
      await Future.wait([
        refresh(),
        ref.read(roomsProvider.notifier).refresh(),
        if (hasAdminAccess)
          ref.read(adminTransactionsProvider.notifier).refresh(),
      ]);

      if (!ref.mounted) return updated;
      state = state.copyWith(
        isUpdating: false,
        clearCancellingId: true,
        clearError: true,
      );
      return updated;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isUpdating: false,
        clearCancellingId: true,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isUpdating: false,
        clearCancellingId: true,
        errorMessage: 'Không thể hủy đơn đặt phòng lúc này. Vui lòng thử lại.',
      );
      return null;
    }
  }

  /// Admin alias for cancelling a booking via `PUT /public/bookings/{id}/status`.
  Future<BookingModel?> cancelBooking(String bookingId) =>
      cancelMyBooking(bookingId);

  /// Cancels a held VietQR booking via `PUT /public/bookings/{id}/status`.
  Future<BookingModel?> cancelHeldBooking(String bookingId) =>
      cancelMyBooking(bookingId);

  /// Confirms customer VietQR payment for a held booking via `POST /public/bookings/{id}/confirm-payment`.
  Future<({BookingModel booking, TransactionModel? transaction})?>
      confirmVietQrPayment(
    String bookingId,
    Map<String, dynamic> txPayload,
  ) async {
    state = state.copyWith(isUpdating: true, clearError: true);
    try {
      final result = await ref
          .read(bookingsRepositoryProvider)
          .confirmBookingPayment(bookingId, txPayload);
      if (!ref.mounted) return result;

      final updatedBooking = result.booking;
      final existingIndex =
          state.bookings.indexWhere((b) => b.id == updatedBooking.id);
      final nextList = existingIndex >= 0
          ? [
              for (final item in state.bookings)
                if (item.id == updatedBooking.id) updatedBooking else item,
            ]
          : [updatedBooking, ...state.bookings];
      state = state.copyWith(
        bookings: List<BookingModel>.unmodifiable(nextList),
        clearError: true,
      );

      final hasAdminAccess = ref.read(authProvider).hasAdminAccess;
      await Future.wait([
        refresh().catchError((_) {}),
        ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        if (hasAdminAccess)
          ref
              .read(adminTransactionsProvider.notifier)
              .refresh()
              .catchError((_) {}),
      ]);

      if (!ref.mounted) return result;
      state = state.copyWith(isUpdating: false, clearError: true);
      return result;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isUpdating: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isUpdating: false,
        errorMessage:
            'Không thể xác nhận thanh toán VietQR lúc này. Vui lòng thử lại.',
      );
      return null;
    }
  }

  /// Finalizes checkout & billing: creates settlement transaction FIRST if [remaining] > 0,
  /// then marks booking `Đã hoàn thành` (passing `minibar` for server-side recomputation),
  /// transitions room to `Đang dọn`, and syncs all stores.
  Future<bool> finalizeCheckout({
    required RoomModel room,
    BookingModel? booking,
    required double totalAmount,
    required double remaining,
    required String method,
    required String staffName,
    double minibar = 0.0,
  }) async {
    state = state.copyWith(isUpdating: true, clearError: true);

    try {
      final bookingsRepo = ref.read(bookingsRepositoryProvider);
      final roomsRepo = ref.read(roomsRepositoryProvider);

      if (remaining > 0) {
        final now = DateTime.now();
        final resolvedGuest = booking?.customerName.trim().isNotEmpty == true
            ? booking!.customerName.trim()
            : (room.currentGuest?.trim().isNotEmpty == true
                ? room.currentGuest!.trim()
                : 'Khách Lưu Trú');
        final tx = TransactionModel(
          id: generateUniqueBookingCode('TX-'),
          bookingId: booking?.id ?? 'P-${room.id}',
          customerName: resolvedGuest,
          type: 'Quyết toán trả phòng ${room.id}',
          method: method,
          amount: remaining,
          date: DateFormat('dd/MM/yyyy HH:mm').format(now),
          year: now.year,
          month: now.month,
          staff: staffName.trim().isNotEmpty ? staffName.trim() : 'Lễ tân',
          status: TransactionStatus.completed,
          createdAtInstant: now.toUtc(),
        );
        await bookingsRepo.createTransaction(tx);
      }

      if (booking != null) {
        final updatedBooking = await bookingsRepo.updateBookingStatus(
          booking.id,
          BookingStatus.completed,
          minibar: minibar >= 0 ? minibar : 0.0,
        );
        if (ref.mounted) {
          final replaced = [
            for (final item in state.bookings)
              if (item.id == updatedBooking.id) updatedBooking else item,
          ];
          state = state.copyWith(
            bookings: List<BookingModel>.unmodifiable(replaced),
          );
        }
      }

      await roomsRepo.saveRoom(
        room.copyWith(
          status: RoomStatus.cleaning,
          clearCurrentGuest: true,
        ),
      );

      if (!ref.mounted) return true;

      final hasAdminAccess = ref.read(authProvider).hasAdminAccess;
      await Future.wait([
        refresh().catchError((_) {}),
        ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        if (hasAdminAccess)
          ref
              .read(adminTransactionsProvider.notifier)
              .refresh()
              .catchError((_) {}),
      ]);

      if (!ref.mounted) return true;
      state = state.copyWith(
        isUpdating: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isUpdating: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isUpdating: false,
        errorMessage:
            'Không thể hoàn tất quyết toán trả phòng lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }
}

/// Primary bookings state provider.
final bookingsProvider = NotifierProvider<BookingsNotifier, BookingsState>(
  BookingsNotifier.new,
);

/// Customer-scoped bookings matching current authenticated user's `userId`, `username`, or `cccd`.
final myBookingsProvider = Provider<List<BookingModel>>((ref) {
  final user = ref.watch(authProvider.select((s) => s.user));
  final bookingsState = ref.watch(bookingsProvider);
  return bookingsState.myBookingsFor(user);
});

/// Customer-scoped bookings filtered by the active status filter chip.
final filteredMyBookingsProvider = Provider<List<BookingModel>>((ref) {
  final user = ref.watch(authProvider.select((s) => s.user));
  final bookingsState = ref.watch(bookingsProvider);
  return bookingsState.filteredMyBookingsFor(user);
});
