import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_repository.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Immutable Riverpod state holding internal staff accounts and mutation status.
@immutable
class StaffState {
  const StaffState({
    this.staffUsers = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.busyStaffIds = const {},
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<UserModel> staffUsers;
  final bool isLoading;
  final bool isRefreshing;
  final bool isSubmitting;
  final Set<String> busyStaffIds;
  final bool hasLoaded;
  final String? errorMessage;

  int get activeCount => staffUsers.where((u) => !u.isLocked).length;

  int get lockedCount => staffUsers.where((u) => u.isLocked).length;

  bool isBusy(String staffId) => busyStaffIds.contains(staffId);

  StaffState copyWith({
    List<UserModel>? staffUsers,
    bool? isLoading,
    bool? isRefreshing,
    bool? isSubmitting,
    Set<String>? busyStaffIds,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StaffState(
      staffUsers: staffUsers ?? this.staffUsers,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      busyStaffIds: busyStaffIds ?? this.busyStaffIds,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StaffState &&
        listEquals(other.staffUsers, staffUsers) &&
        other.isLoading == isLoading &&
        other.isRefreshing == isRefreshing &&
        other.isSubmitting == isSubmitting &&
        setEquals(other.busyStaffIds, busyStaffIds) &&
        other.hasLoaded == hasLoaded &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(staffUsers),
        isLoading,
        isRefreshing,
        isSubmitting,
        Object.hashAllUnordered(busyStaffIds),
        hasLoaded,
        errorMessage,
      );
}

/// Riverpod notifier managing staff CRUD, lock/unlock, and deletion.
class StaffNotifier extends Notifier<StaffState> {
  Future<void>? _loadFuture;

  @override
  StaffState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        _loadFuture = null;
        state = const StaffState();
      }
    });
    return const StaffState();
  }

  /// Syncs staff pushed from [AdminContextNotifier.loadStaffAndRoles] without extra calls.
  void syncFromServer(List<UserModel> staff) {
    if (!ref.mounted) return;
    state = state.copyWith(
      staffUsers: List<UserModel>.unmodifiable(staff),
      hasLoaded: true,
      clearError: true,
    );
  }

  /// Loads internal staff via `GET /public/staff`, deduplicating concurrent calls.
  Future<void> loadStaff({bool force = false}) {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const StaffState();
      return Future.value();
    }

    if (!force) {
      if (state.hasLoaded) return Future.value();
      if (_loadFuture != null) return _loadFuture!;
    }

    final future = _fetchStaff(isRefresh: false);
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  /// Refreshes internal staff from server while keeping current rows on error.
  Future<void> refresh() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const StaffState();
      return;
    }
    await _fetchStaff(isRefresh: true);
  }

  /// Creates or updates a staff member via `POST /public/staff`.
  Future<UserModel?> saveStaff(StaffSavePayload payload) async {
    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final saved = await ref.read(staffRepositoryProvider).saveStaff(payload);
      if (!ref.mounted) return null;

      final isUpdate = state.staffUsers.any((s) => s.id == saved.id);
      final nextList = isUpdate
          ? [
              for (final s in state.staffUsers)
                if (s.id == saved.id) saved else s,
            ]
          : [...state.staffUsers, saved];

      final immutableList = List<UserModel>.unmodifiable(nextList);
      state = state.copyWith(
        staffUsers: immutableList,
        isSubmitting: false,
        hasLoaded: true,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateStaffUsers(immutableList);

      await _handleSelfLockIfNeeded(saved);
      return saved;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: AppL10n.tr(
          'Không thể lưu thông tin nhân sự lúc này.',
          'Unable to save staff member right now.',
        ),
      );
      return null;
    }
  }

  /// Toggles active/locked status via `PATCH /public/staff/{id}/toggle-status`.
  Future<UserModel?> toggleStaffStatus(UserModel staff) async {
    if (staff.isSysAdmin) {
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Không thể tạm khóa tài khoản SysAdmin.',
          'Cannot lock the SysAdmin account.',
        ),
      );
      return null;
    }
    if (state.busyStaffIds.contains(staff.id)) return null;

    state = state.copyWith(
      busyStaffIds: Set<String>.unmodifiable({...state.busyStaffIds, staff.id}),
      clearError: true,
    );

    try {
      final updated =
          await ref.read(staffRepositoryProvider).toggleStaffStatus(staff.id);
      if (!ref.mounted) return null;

      final nextList = List<UserModel>.unmodifiable([
        for (final s in state.staffUsers)
          if (s.id == staff.id) updated else s,
      ]);

      state = state.copyWith(
        staffUsers: nextList,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateStaffUsers(nextList);

      await _handleSelfLockIfNeeded(updated);
      return updated;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(errorMessage: e.message);
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Không thể thay đổi trạng thái tài khoản nhân sự.',
          'Unable to update staff account status.',
        ),
      );
      return null;
    } finally {
      if (ref.mounted) {
        final nextBusy = Set<String>.from(state.busyStaffIds)..remove(staff.id);
        state = state.copyWith(busyStaffIds: Set<String>.unmodifiable(nextBusy));
      }
    }
  }

  /// Deletes a staff member via `DELETE /public/staff/{id}`.
  Future<bool> deleteStaff(UserModel staff) async {
    if (staff.isSysAdmin) {
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Không thể xóa tài khoản quản trị cấp cao SysAdmin.',
          'Cannot delete the SysAdmin account.',
        ),
      );
      return false;
    }
    if (state.busyStaffIds.contains(staff.id)) return false;

    state = state.copyWith(
      busyStaffIds: Set<String>.unmodifiable({...state.busyStaffIds, staff.id}),
      clearError: true,
    );

    try {
      await ref.read(staffRepositoryProvider).deleteStaff(staff.id);
      if (!ref.mounted) return false;

      final nextList = List<UserModel>.unmodifiable(
        state.staffUsers.where((s) => s.id != staff.id),
      );
      state = state.copyWith(
        staffUsers: nextList,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateStaffUsers(nextList);

      final currentUser = ref.read(authProvider).user;
      if (currentUser != null && currentUser.id == staff.id) {
        await ref.read(authProvider.notifier).logout();
      }
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Không thể xóa tài khoản nhân sự lúc này.',
          'Unable to delete staff account right now.',
        ),
      );
      return false;
    } finally {
      if (ref.mounted) {
        final nextBusy = Set<String>.from(state.busyStaffIds)..remove(staff.id);
        state = state.copyWith(busyStaffIds: Set<String>.unmodifiable(nextBusy));
      }
    }
  }

  Future<void> _handleSelfLockIfNeeded(UserModel updated) async {
    final currentUser = ref.read(authProvider).user;
    if (currentUser == null) return;
    final isSameUser = currentUser.id == updated.id ||
        (updated.email != null &&
            updated.email!.isNotEmpty &&
            updated.email == currentUser.email);
    if (isSameUser && updated.isLocked) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  Future<void> _fetchStaff({required bool isRefresh}) async {
    state = state.copyWith(
      isLoading: !isRefresh,
      isRefreshing: isRefresh,
      clearError: true,
    );
    try {
      final fetched = await ref.read(staffRepositoryProvider).getStaff();
      if (!ref.mounted) return;

      final immutableList = List<UserModel>.unmodifiable(fetched);
      state = state.copyWith(
        staffUsers: immutableList,
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateStaffUsers(immutableList);
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: AppL10n.tr(
          'Không thể tải danh sách nhân sự lúc này.',
          'Unable to load staff list right now.',
        ),
      );
    }
  }
}

/// Primary Riverpod provider for internal staff management.
final staffProvider = NotifierProvider<StaffNotifier, StaffState>(
  StaffNotifier.new,
);
