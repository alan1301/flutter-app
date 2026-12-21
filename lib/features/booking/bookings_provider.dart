import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/booking/bookings_state.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

export 'package:hotel_mobile_app/features/booking/bookings_state.dart';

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
        errorMessage: AppL10n.tr(
          'Không thể tải danh sách đơn đặt phòng. Vui lòng thử lại.',
          'Unable to load bookings. Please try again.',
        ),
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
        errorMessage: AppL10n.tr(
          'Không thể làm mới danh sách đơn đặt phòng lúc này.',
          'Unable to refresh bookings right now.',
        ),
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
          ref.read(transactionsProvider.notifier).refresh(),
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
        errorMessage: AppL10n.tr(
          'Không thể hủy đơn đặt phòng lúc này. Vui lòng thử lại.',
          'Unable to cancel this booking right now. Please try again.',
        ),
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

  /// Changes the room assigned to [bookingId] via `PUT /public/bookings/{id}/change-room`,
  /// then refreshes bookings, rooms, and (for staff) transactions.
  Future<BookingModel?> changeBookingRoom(
    String bookingId,
    String targetRoomId,
  ) async {
    state = state.copyWith(isUpdating: true, clearError: true);

    try {
      final updated = await ref
          .read(bookingsRepositoryProvider)
          .changeBookingRoom(bookingId, targetRoomId);
      if (!ref.mounted) return updated;

      final existingIndex =
          state.bookings.indexWhere((item) => item.id == updated.id);
      final replaced = existingIndex >= 0
          ? [
              for (final item in state.bookings)
                if (item.id == updated.id) updated else item,
            ]
          : [updated, ...state.bookings];
      state = state.copyWith(
        bookings: List<BookingModel>.unmodifiable(replaced),
        clearError: true,
      );

      final hasAdminAccess = ref.read(authProvider).hasAdminAccess;
      await Future.wait([
        refresh().catchError((_) {}),
        ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        if (hasAdminAccess)
          ref
              .read(transactionsProvider.notifier)
              .refresh()
              .catchError((_) {}),
      ]);

      if (!ref.mounted) return updated;
      state = state.copyWith(isUpdating: false, clearError: true);
      return updated;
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
        errorMessage: AppL10n.tr(
          'Không thể đổi phòng cho đơn đặt phòng lúc này. Vui lòng thử lại.',
          'Unable to change room for this booking right now. Please try again.',
        ),
      );
      return null;
    }
  }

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
              .read(transactionsProvider.notifier)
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
        errorMessage: AppL10n.tr(
          'Không thể xác nhận thanh toán VietQR lúc này. Vui lòng thử lại.',
          'Unable to confirm VietQR payment right now. Please try again.',
        ),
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
              .read(transactionsProvider.notifier)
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
        errorMessage: AppL10n.tr(
          'Không thể hoàn tất quyết toán trả phòng lúc này. Vui lòng thử lại.',
          'Unable to finalize checkout settlement right now. Please try again.',
        ),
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
