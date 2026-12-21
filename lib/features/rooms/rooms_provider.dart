import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_admin_actions.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_state.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

export 'package:hotel_mobile_app/features/rooms/rooms_state.dart';

/// Riverpod notifier managing room catalog, date-range availability, and search filtering.
class RoomsNotifier extends Notifier<RoomsState> with RoomsAdminActionsMixin {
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
        errorMessage: AppL10n.tr(
          'Không thể tải danh sách phòng. Vui lòng thử lại.',
          'Unable to load rooms. Please try again.',
        ),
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
  @override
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
        errorMessage: AppL10n.tr(
          'Không thể làm mới danh sách phòng lúc này.',
          'Unable to refresh rooms right now.',
        ),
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
      return AppL10n.tr(
        'Ngày trả phòng phải sau ngày nhận phòng.',
        'Check-out date must be after check-in date.',
      );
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
}

/// Primary rooms catalog state provider.
final roomsProvider = NotifierProvider<RoomsNotifier, RoomsState>(
  RoomsNotifier.new,
);
