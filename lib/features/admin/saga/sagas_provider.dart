import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_repository.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/booking_saga_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Immutable state for the Admin Saga Monitor.
@immutable
class SagasState {
  const SagasState({
    this.sagas = const [],
    this.statusFilter = 'ALL',
    this.isLoading = false,
    this.isSimulating = false,
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<BookingSagaModel> sagas;
  final String statusFilter;
  final bool isLoading;
  final bool isSimulating;
  final bool hasLoaded;
  final String? errorMessage;

  List<BookingSagaModel> get filteredSagas {
    final sorted = [...sagas]..sort((a, b) {
        final tsA = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final tsB = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return tsB.compareTo(tsA);
      });
    if (statusFilter == 'ALL') return List.unmodifiable(sorted);
    return List.unmodifiable(
      sorted.where((s) => s.status.toUpperCase() == statusFilter),
    );
  }

  SagasState copyWith({
    List<BookingSagaModel>? sagas,
    String? statusFilter,
    bool? isLoading,
    bool? isSimulating,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SagasState(
      sagas: sagas ?? this.sagas,
      statusFilter: statusFilter ?? this.statusFilter,
      isLoading: isLoading ?? this.isLoading,
      isSimulating: isSimulating ?? this.isSimulating,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Riverpod notifier for loading Saga logs and running SysAdmin Saga Rollback demos.
class SagasNotifier extends Notifier<SagasState> {
  Future<void>? _loadFuture;

  @override
  SagasState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        _loadFuture = null;
        state = const SagasState();
      }
    });
    return const SagasState();
  }

  Future<void> loadSagas({bool force = false}) {
    if (!ref.read(authProvider).hasAdminAccess) {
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

  Future<void> refresh() => loadSagas(force: true);

  Future<void> _performLoad() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final fetched = await ref.read(sagasRepositoryProvider).getSagas();
      if (!ref.mounted) return;
      state = state.copyWith(
        sagas: List<BookingSagaModel>.unmodifiable(fetched),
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
          'Không thể tải nhật ký Saga lúc này.',
          'Unable to load Saga logs right now.',
        ),
      );
    }
  }

  void setStatusFilter(String filter) {
    state = state.copyWith(statusFilter: filter);
  }

  /// Triggers a simulated payment failure (`simulatePaymentFailure=true`) on a future date
  /// to demonstrate automatic Saga Compensation (`LOCK_INVENTORY` -> `CREATE_BOOKING` ->
  /// `INITIALIZE_PAYMENT` fail -> `COMPENSATE_PAYMENT` -> `CANCEL_BOOKING_RECORD` -> `RELEASE_LOCKS`).
  /// Returns `(sagaId, message)`.
  Future<({String? sagaId, String message})> simulateRollback(
    RoomModel targetRoom,
  ) async {
    state = state.copyWith(isSimulating: true, clearError: true);
    final checkInDate = DateTime.now().add(const Duration(days: 30));
    final checkOutDate = checkInDate.add(const Duration(days: 1));
    final checkIn = RoomsFilter.formatIsoDate(checkInDate);
    final checkOut = RoomsFilter.formatIsoDate(checkOutDate);
    final deposit = (targetRoom.price * 0.5).roundToDouble();

    final simBooking = BookingModel(
      id: generateUniqueBookingCode('BK-SIM-'),
      customerName: 'DEMO SAGA ROLLBACK',
      phone: '0900000000',
      cccd: '000000000000',
      roomId: targetRoom.id,
      roomName: targetRoom.name,
      checkIn: checkIn,
      checkOut: checkOut,
      nights: 1,
      totalAmount: targetRoom.price,
      depositAmount: deposit,
      depositMethod: 'VietQR',
      paidAmount: 0,
      remainingAmount: targetRoom.price,
      status: BookingStatus.pendingCheckIn,
    );

    String failureDetail = AppL10n.tr(
      'Đã kích hoạt hoàn tác giao dịch và giải phóng khóa Phòng ${targetRoom.id}.',
      'Triggered transaction rollback and released lock for Room ${targetRoom.id}.',
    );

    try {
      await ref.read(bookingsRepositoryProvider).createBooking(
            simBooking,
            idempotencyKey: generateUniqueBookingCode('SIM-IDEMP-'),
            simulatePaymentFailure: true,
          );
    } on ApiException catch (e) {
      failureDetail = e.message;
    } catch (e) {
      failureDetail = ApiException.fromError(
        e,
        fallbackMessage: AppL10n.tr(
          'Đã kích hoạt mô phỏng hoàn tác giao dịch nhưng không nhận được phản hồi chi tiết từ máy chủ.',
          'Rollback simulation was triggered, but no detailed response was returned from the server.',
        ),
      ).message;
    }

    await Future.wait([
      refresh().catchError((_) {}),
      ref.read(roomsProvider.notifier).loadAvailability().catchError((_) {}),
    ]);

    if (!ref.mounted) {
      return (sagaId: null, message: failureDetail);
    }

    final newestSaga = state.filteredSagas.isNotEmpty
        ? state.filteredSagas.first
        : null;
    state = state.copyWith(isSimulating: false);
    return (sagaId: newestSaga?.id, message: failureDetail);
  }
}

/// Primary Riverpod provider for Admin Saga Monitor.
final sagasProvider = NotifierProvider<SagasNotifier, SagasState>(
  SagasNotifier.new,
);
