import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_repository.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Immutable Riverpod state holding deduplicated RBAC roles & dirty tracking.
@immutable
class RolesState {
  const RolesState({
    this.roles = const [],
    this.serverRoles = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.isSaving = false,
    this.hasLoaded = false,
    this.errorMessage,
  });

  final List<RoleModel> roles;
  final List<RoleModel> serverRoles;
  final bool isLoading;
  final bool isRefreshing;
  final bool isSaving;
  final bool hasLoaded;
  final String? errorMessage;

  /// True when local permission toggles have not yet been saved to the server.
  bool get hasUnsavedChanges => !listEquals(roles, serverRoles);

  RolesState copyWith({
    List<RoleModel>? roles,
    List<RoleModel>? serverRoles,
    bool? isLoading,
    bool? isRefreshing,
    bool? isSaving,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RolesState(
      roles: roles ?? this.roles,
      serverRoles: serverRoles ?? this.serverRoles,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSaving: isSaving ?? this.isSaving,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RolesState &&
        listEquals(other.roles, roles) &&
        listEquals(other.serverRoles, serverRoles) &&
        other.isLoading == isLoading &&
        other.isRefreshing == isRefreshing &&
        other.isSaving == isSaving &&
        other.hasLoaded == hasLoaded &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(roles),
        Object.hashAll(serverRoles),
        isLoading,
        isRefreshing,
        isSaving,
        hasLoaded,
        errorMessage,
      );
}

/// Riverpod notifier managing RBAC role definitions and permission toggles.
class RolesNotifier extends Notifier<RolesState> {
  static const Set<String> protectedSystemRoles = {
    'ROLE_SYSADMIN',
    'ROLE_ADMIN',
    'ROLE_MANAGER',
    'ROLE_RECEPTIONIST',
    'ROLE_CASHIER',
    'ROLE_HOUSEKEEPING',
    'ROLE_USER',
  };

  Future<void>? _loadFuture;

  @override
  RolesState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!next.isAuthenticated ||
          !next.hasAdminAccess ||
          previous?.user?.id != next.user?.id) {
        _loadFuture = null;
        state = const RolesState();
      }
    });
    return const RolesState();
  }

  /// Syncs roles pushed from [AdminContextNotifier.loadStaffAndRoles] without overriding unsaved edits.
  void syncFromServer(List<RoleModel> fetched) {
    if (!ref.mounted) return;
    final deduped = List<RoleModel>.unmodifiable(RbacHelper.dedupeRoles(fetched));
    if (state.hasUnsavedChanges) {
      state = state.copyWith(
        serverRoles: deduped,
        hasLoaded: true,
      );
    } else {
      state = state.copyWith(
        roles: deduped,
        serverRoles: deduped,
        hasLoaded: true,
        clearError: true,
      );
    }
  }

  /// Loads deduplicated roles via `GET /public/roles`.
  Future<void> loadRoles({bool force = false}) {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      _loadFuture = null;
      state = const RolesState();
      return Future.value();
    }

    if (!force) {
      if (state.hasLoaded) return Future.value();
      if (_loadFuture != null) return _loadFuture!;
    }

    final future = _fetchRoles(isRefresh: false);
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  /// Discards local unsaved changes and reloads the latest matrix from the server.
  Future<bool> resetFromServer() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated || !auth.hasAdminAccess) {
      return false;
    }
    return _fetchRoles(isRefresh: true, forceReplaceLocal: true);
  }

  /// Locally toggles [permKey] on [roleId] in the editable permission matrix.
  void togglePermission(String roleId, String permKey) {
    final canonicalTarget = RbacHelper.normalizeRoleId(roleId);
    final updated = [
      for (final role in state.roles)
        if (RbacHelper.normalizeRoleId(role.id) == canonicalTarget)
          role.copyWith(
            permissions: {
              ...role.permissions,
              permKey: !role.hasPermissionKey(permKey),
            },
          )
        else
          role,
    ];
    state = state.copyWith(
      roles: List<RoleModel>.unmodifiable(updated),
      clearError: true,
    );
  }

  /// Creates a new role via `PUT /public/roles/{id}` and updates [AdminContextNotifier].
  Future<RoleModel?> createRole({
    required String rawId,
    required String name,
    required String badgeColor,
    required String description,
  }) async {
    final normalizedId = RbacHelper.normalizeRoleId(rawId);
    if (normalizedId.isEmpty) {
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Mã vai trò không hợp lệ. Vui lòng nhập chữ cái hoặc số không dấu.',
          'Invalid role ID. Please enter ASCII letters or numbers.',
        ),
      );
      return null;
    }

    final duplicate = state.roles.any(
      (r) => RbacHelper.normalizeRoleId(r.id) == normalizedId,
    );
    if (duplicate) {
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          "Mã vai trò '$normalizedId' đã tồn tại trong hệ thống.",
          "Role ID '$normalizedId' already exists in the system.",
        ),
      );
      return null;
    }

    final trimmedName = name.trim();
    final trimmedDesc = description.trim();
    final newRole = RoleModel(
      id: normalizedId,
      name: trimmedName,
      badgeColor: badgeColor.trim().isNotEmpty ? badgeColor.trim() : '#0284c7',
      description: trimmedDesc.isNotEmpty ? trimmedDesc : trimmedName,
      permissions: const <String, bool>{
        'view_kpi': true,
        'manage_rooms': false,
        'manage_bookings': true,
      },
    );

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved =
          await ref.read(rolesRepositoryProvider).updateRole(newRole);
      if (!ref.mounted) return null;

      final nextRoles = List<RoleModel>.unmodifiable(
        RbacHelper.dedupeRoles([...state.roles, saved]),
      );
      final nextServer = List<RoleModel>.unmodifiable(
        RbacHelper.dedupeRoles([...state.serverRoles, saved]),
      );
      state = state.copyWith(
        roles: nextRoles,
        serverRoles: nextServer,
        isSaving: false,
        hasLoaded: true,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateRolesConfig(nextRoles);
      return saved;
    } on ApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(isSaving: false, errorMessage: e.message);
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSaving: false,
        errorMessage: AppL10n.tr(
          'Không thể tạo vai trò mới lúc này.',
          'Unable to create a new role right now.',
        ),
      );
      return null;
    }
  }

  /// Deletes a custom role definition via `DELETE /public/roles/{id}`.
  Future<bool> deleteRole(String roleId) async {
    final canonicalId = RbacHelper.normalizeRoleId(roleId);
    if (canonicalId.isEmpty) {
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Mã vai trò không hợp lệ.',
          'Invalid role ID.',
        ),
      );
      return false;
    }
    if (protectedSystemRoles.contains(canonicalId)) {
      state = state.copyWith(
        errorMessage: AppL10n.tr(
          'Không thể xóa vai trò hệ thống mặc định: $canonicalId',
          'Cannot delete default system role: $canonicalId',
        ),
      );
      return false;
    }
    if (state.isSaving) return false;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(rolesRepositoryProvider).deleteRole(canonicalId);
      if (!ref.mounted) return false;

      final nextRoles = List<RoleModel>.unmodifiable(
        state.roles
            .where((r) => RbacHelper.normalizeRoleId(r.id) != canonicalId)
            .toList(growable: false),
      );
      final nextServer = List<RoleModel>.unmodifiable(
        state.serverRoles
            .where((r) => RbacHelper.normalizeRoleId(r.id) != canonicalId)
            .toList(growable: false),
      );
      state = state.copyWith(
        roles: nextRoles,
        serverRoles: nextServer,
        isSaving: false,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateRolesConfig(nextRoles);
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isSaving: false, errorMessage: e.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSaving: false,
        errorMessage: AppL10n.tr(
          'Không thể xóa vai trò này lúc này.',
          'Unable to delete this role right now.',
        ),
      );
      return false;
    }
  }

  /// Persists ONLY modified role definitions in [state.roles] via `PUT /public/roles/{id}` (dirty tracking).
  Future<bool> saveAllRoles() async {
    if (state.isSaving || state.roles.isEmpty) return false;

    final serverById = <String, RoleModel>{
      for (final sr in state.serverRoles)
        RbacHelper.normalizeRoleId(sr.id): sr,
    };

    final dirtyRoles = state.roles.where((role) {
      final canonicalId = RbacHelper.normalizeRoleId(role.id);
      if (canonicalId.isEmpty || canonicalId == 'ROLE_SYSADMIN') return false;
      final serverRole = serverById[canonicalId];
      if (serverRole == null) return true;
      return !mapEquals(role.permissions, serverRole.permissions) ||
          role.name != serverRole.name ||
          role.description != serverRole.description ||
          role.badgeColor != serverRole.badgeColor;
    }).toList(growable: false);

    if (dirtyRoles.isEmpty) {
      return true;
    }

    state = state.copyWith(isSaving: true, clearError: true);
    final repo = ref.read(rolesRepositoryProvider);

    try {
      final updatedById = <String, RoleModel>{};
      for (final role in dirtyRoles) {
        final saved = await repo.updateRole(role);
        updatedById[RbacHelper.normalizeRoleId(saved.id)] = saved;
      }
      if (!ref.mounted) return false;

      final mergedList = state.roles.map((role) {
        final cid = RbacHelper.normalizeRoleId(role.id);
        return updatedById[cid] ?? role;
      }).toList(growable: false);

      final deduped = List<RoleModel>.unmodifiable(
        RbacHelper.dedupeRoles(mergedList),
      );
      state = state.copyWith(
        roles: deduped,
        serverRoles: deduped,
        isSaving: false,
        hasLoaded: true,
        clearError: true,
      );
      ref.read(adminContextProvider.notifier).updateRolesConfig(deduped);
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isSaving: false, errorMessage: e.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSaving: false,
        errorMessage: AppL10n.tr(
          'Không thể lưu cấu hình phân quyền lên máy chủ.',
          'Unable to save permission configuration to the server.',
        ),
      );
      return false;
    }
  }

  Future<bool> _fetchRoles({
    required bool isRefresh,
    bool forceReplaceLocal = false,
  }) async {
    state = state.copyWith(
      isLoading: !isRefresh,
      isRefreshing: isRefresh,
      clearError: true,
    );
    try {
      final fetched = await ref.read(rolesRepositoryProvider).getRoles();
      if (!ref.mounted) return false;

      final deduped =
          List<RoleModel>.unmodifiable(RbacHelper.dedupeRoles(fetched));
      final replaceLocal = forceReplaceLocal || !state.hasUnsavedChanges;
      state = state.copyWith(
        roles: replaceLocal ? deduped : state.roles,
        serverRoles: deduped,
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        clearError: true,
      );
      if (replaceLocal) {
        ref.read(adminContextProvider.notifier).updateRolesConfig(deduped);
      }
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        errorMessage: AppL10n.tr(
          'Không thể tải cấu hình vai trò lúc này.',
          'Unable to load role configuration right now.',
        ),
      );
      return false;
    }
  }
}

/// Primary Riverpod provider for RBAC roles & permission matrix configuration.
final rolesProvider = NotifierProvider<RolesNotifier, RolesState>(
  RolesNotifier.new,
);
