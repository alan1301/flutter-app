import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_repository.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_repository.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Navigation descriptor for an admin module tab.
@immutable
class AdminNavTab {
  const AdminNavTab({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.title,
    required this.icon,
    required this.activeIcon,
    this.inBottomNav = false,
  });

  final String id;
  final String label;
  final String shortLabel;
  final String title;
  final IconData icon;
  final IconData activeIcon;
  final bool inBottomNav;
}

/// Ordered list of all 7 admin module tabs.
const List<AdminNavTab> kAdminNavTabs = [
  AdminNavTab(
    id: AdminTabIds.dashboard,
    label: 'Dashboard',
    shortLabel: 'Dashboard',
    title: 'Dashboard',
    icon: Icons.analytics_outlined,
    activeIcon: Icons.analytics_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.roomsManagement,
    label: 'Quản Lý Phòng',
    shortLabel: 'Phòng',
    title: 'Quản Lý Phòng',
    icon: Icons.meeting_room_outlined,
    activeIcon: Icons.meeting_room_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.bookingsManagement,
    label: 'Quản Lý Đặt Phòng & CCCD',
    shortLabel: 'Đơn đặt',
    title: 'Quản Lý Đặt Phòng',
    icon: Icons.book_online_outlined,
    activeIcon: Icons.book_online_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.sagaMonitor,
    label: 'Giám Sát Saga',
    shortLabel: 'Saga',
    title: 'Giám Sát Saga & Giao Dịch Phân Tán',
    icon: Icons.account_tree_outlined,
    activeIcon: Icons.account_tree_rounded,
    inBottomNav: false,
  ),
  AdminNavTab(
    id: AdminTabIds.financialLedger,
    label: 'Sổ Quỹ & Thu Chi',
    shortLabel: 'Sổ quỹ',
    title: 'Sổ Quỹ & Thu Chi',
    icon: Icons.account_balance_wallet_outlined,
    activeIcon: Icons.account_balance_wallet_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.usersManagement,
    label: 'Quản Trị Viên & Nhân Sự',
    shortLabel: 'Nhân sự',
    title: 'Quản Trị Viên & Nhân Sự',
    icon: Icons.badge_outlined,
    activeIcon: Icons.badge_rounded,
    inBottomNav: false,
  ),
  AdminNavTab(
    id: AdminTabIds.permissionsConfig,
    label: 'Cấu Hình Phân Quyền',
    shortLabel: 'Phân quyền',
    title: 'Cấu Hình Phân Quyền',
    icon: Icons.admin_panel_settings_outlined,
    activeIcon: Icons.admin_panel_settings_rounded,
    inBottomNav: false,
  ),
];

/// Immutable Riverpod state holding admin RBAC context, role simulator, and active tab.
@immutable
class AdminContextState {
  const AdminContextState({
    this.currentUser,
    this.activeStaffId = '',
    this.staffUsers = const [],
    this.rolesConfig = const [],
    this.activeTabId = AdminTabIds.dashboard,
    this.isLoadingMeta = false,
    this.hasLoadedMeta = false,
  });

  final UserModel? currentUser;
  final String activeStaffId;
  final List<UserModel> staffUsers;
  final List<RoleModel> rolesConfig;
  final String activeTabId;
  final bool isLoadingMeta;
  final bool hasLoadedMeta;

  /// Only `ROLE_SYSADMIN` can simulate another staff account in the Role Simulator.
  bool get isSysAdminUser => currentUser?.isSysAdmin ?? false;
  bool get canSwitchRoles => isSysAdminUser;

  /// Currently simulated staff record when SysAdmin switches roles.
  UserModel? get simulatedStaff {
    if (!isSysAdminUser || activeStaffId.trim().isEmpty) return null;
    for (final staff in staffUsers) {
      if (staff.id == activeStaffId) return staff;
    }
    return null;
  }

  /// Effective staff account driving RBAC checks (simulated staff for SysAdmin, else self).
  UserModel? get effectiveStaff => simulatedStaff ?? currentUser;

  /// True when SysAdmin is currently simulating a different staff user.
  bool get isSimulatingOtherStaff =>
      isSysAdminUser &&
      simulatedStaff != null &&
      currentUser != null &&
      simulatedStaff!.id != currentUser!.id;

  /// Resolved role configuration entry for [effectiveStaff].
  RoleModel? get activeRole {
    final target = effectiveStaff;
    if (target == null || rolesConfig.isEmpty) return null;
    final primaryRoleId = RbacHelper.normalizeRoleId(
      target.roleId.isNotEmpty
          ? target.roleId
          : (target.roles.isNotEmpty ? target.roles.first : ''),
    );
    final userRoles = target.roles
        .map(RbacHelper.normalizeRoleId)
        .where((r) => r.isNotEmpty)
        .toSet();

    for (final role in rolesConfig) {
      final normRoleId = RbacHelper.normalizeRoleId(role.id);
      if (normRoleId == primaryRoleId || userRoles.contains(normRoleId)) {
        return role;
      }
    }
    return null;
  }

  /// Evaluates [permKey] using simulated staff (SysAdmin only), `effectivePermissions`, or role matrix.
  bool checkPermission(String permKey) {
    final user = currentUser;
    if (user == null || !user.hasAdminAccess || user.isLocked) {
      return false;
    }

    if (isSysAdminUser) {
      final sim = simulatedStaff;
      if (sim != null) {
        if (sim.id != user.id || rolesConfig.isNotEmpty) {
          return RbacHelper.hasPermission(sim, rolesConfig, permKey);
        }
      }
    }

    if (user.effectivePermissions.containsKey(permKey)) {
      return user.effectivePermissions[permKey] == true;
    }
    final upperKey = permKey.toUpperCase();
    if (user.effectivePermissions.containsKey(upperKey)) {
      return user.effectivePermissions[upperKey] == true;
    }

    return RbacHelper.hasPermission(user, rolesConfig, permKey);
  }

  /// Checks whether the current RBAC context can access [tabId].
  bool canAccessAdminTab(String tabId) {
    return RbacHelper.canAccessAdminTab(tabId, checkPermission);
  }

  /// All admin tabs accessible to the effective RBAC context.
  List<AdminNavTab> get allowedTabs => kAdminNavTabs
      .where((tab) => canAccessAdminTab(tab.id))
      .toList(growable: false);

  /// Bottom navigation tabs (subset of Dashboard, Phòng, Đơn đặt, Sổ quỹ) allowed by RBAC.
  List<AdminNavTab> get bottomNavTabs => allowedTabs
      .where((tab) => tab.inBottomNav)
      .toList(growable: false);

  /// Descriptor of the currently selected admin tab.
  AdminNavTab? get currentTab {
    for (final tab in kAdminNavTabs) {
      if (tab.id == activeTabId) return tab;
    }
    return null;
  }

  AdminContextState copyWith({
    UserModel? currentUser,
    bool clearCurrentUser = false,
    String? activeStaffId,
    List<UserModel>? staffUsers,
    List<RoleModel>? rolesConfig,
    String? activeTabId,
    bool? isLoadingMeta,
    bool? hasLoadedMeta,
  }) {
    return AdminContextState(
      currentUser: clearCurrentUser ? null : (currentUser ?? this.currentUser),
      activeStaffId: activeStaffId ?? this.activeStaffId,
      staffUsers: staffUsers ?? this.staffUsers,
      rolesConfig: rolesConfig ?? this.rolesConfig,
      activeTabId: activeTabId ?? this.activeTabId,
      isLoadingMeta: isLoadingMeta ?? this.isLoadingMeta,
      hasLoadedMeta: hasLoadedMeta ?? this.hasLoadedMeta,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminContextState &&
        other.currentUser == currentUser &&
        other.activeStaffId == activeStaffId &&
        listEquals(other.staffUsers, staffUsers) &&
        listEquals(other.rolesConfig, rolesConfig) &&
        other.activeTabId == activeTabId &&
        other.isLoadingMeta == isLoadingMeta &&
        other.hasLoadedMeta == hasLoadedMeta;
  }

  @override
  int get hashCode => Object.hash(
        currentUser,
        activeStaffId,
        Object.hashAll(staffUsers),
        Object.hashAll(rolesConfig),
        activeTabId,
        isLoadingMeta,
        hasLoadedMeta,
      );
}

/// Riverpod notifier managing Admin RBAC context, SysAdmin role simulator, and active admin tab.
class AdminContextNotifier extends Notifier<AdminContextState> {
  Future<void>? _metaFuture;

  @override
  AdminContextState build() {
    ref.listen<AuthState>(authProvider, (previous, next) {
      final nextUser =
          (next.isAuthenticated && next.hasAdminAccess) ? next.user : null;
      if (nextUser == null) {
        _metaFuture = null;
        state = const AdminContextState();
        return;
      }

      final userChanged = previous?.user?.id != nextUser.id;
      final nextActiveStaffId = !nextUser.isSysAdmin
          ? nextUser.id
          : (userChanged || state.activeStaffId.isEmpty
              ? nextUser.id
              : state.activeStaffId);

      final updated = state.copyWith(
        currentUser: nextUser,
        activeStaffId: nextActiveStaffId,
      );
      state = updated.copyWith(activeTabId: _resolveValidTabId(updated));
    });

    final authState = ref.read(authProvider);
    final initialUser =
        (authState.isAuthenticated && authState.hasAdminAccess)
            ? authState.user
            : null;
    final initial = AdminContextState(
      currentUser: initialUser,
      activeStaffId: initialUser?.id ?? '',
    );
    return initial.copyWith(activeTabId: _resolveValidTabId(initial));
  }

  /// Loads `GET /public/roles` and `GET /public/staff` and restores SysAdmin simulator selection.
  Future<void> loadStaffAndRoles() {
    final user = state.currentUser;
    if (user == null || !user.hasAdminAccess) {
      return Future.value();
    }
    if (_metaFuture != null) return _metaFuture!;

    final future = _performLoadStaffAndRoles();
    _metaFuture = future;
    return future.whenComplete(() {
      if (identical(_metaFuture, future)) {
        _metaFuture = null;
      }
    });
  }

  Future<void> _performLoadStaffAndRoles() async {
    final user = state.currentUser;
    if (user == null || !user.hasAdminAccess) return;

    state = state.copyWith(isLoadingMeta: true);

    final rolesRepo = ref.read(rolesRepositoryProvider);
    final staffRepo = ref.read(staffRepositoryProvider);
    final prefs = ref.read(prefsServiceProvider);

    List<RoleModel>? fetchedRoles;
    List<UserModel>? fetchedStaff;
    String? savedStaffId;

    await Future.wait([
      rolesRepo.getRoles().then((r) => fetchedRoles = r).catchError((_) => <RoleModel>[]),
      staffRepo.getStaff().then((s) => fetchedStaff = s).catchError((_) => <UserModel>[]),
      if (user.isSysAdmin)
        prefs
            .readActiveStaffId()
            .then((id) => savedStaffId = id)
            .catchError((_) => null),
    ]);

    if (!ref.mounted) return;
    final latestUser = state.currentUser;
    if (latestUser == null || !latestUser.hasAdminAccess) return;

    final nextRoles = fetchedRoles ?? state.rolesConfig;
    final nextStaff = fetchedStaff ?? state.staffUsers;

    var nextActiveStaffId = latestUser.id;
    if (latestUser.isSysAdmin) {
      final candidate = state.activeStaffId.isNotEmpty
          ? state.activeStaffId
          : (savedStaffId ?? latestUser.id);
      if (nextStaff.isEmpty || nextStaff.any((s) => s.id == candidate)) {
        nextActiveStaffId = candidate;
      } else {
        nextActiveStaffId = latestUser.id;
      }
    }

    final nextState = state.copyWith(
      rolesConfig: List<RoleModel>.unmodifiable(nextRoles),
      staffUsers: List<UserModel>.unmodifiable(nextStaff),
      activeStaffId: nextActiveStaffId,
      isLoadingMeta: false,
      hasLoadedMeta: true,
    );
    state = nextState.copyWith(activeTabId: _resolveValidTabId(nextState));

    if (fetchedRoles != null) {
      ref.read(rolesProvider.notifier).syncFromServer(nextRoles);
    }
    if (fetchedStaff != null) {
      ref.read(staffProvider.notifier).syncFromServer(nextStaff);
    }
  }

  /// Updates staff list in admin context and keeps simulated [activeStaffId] valid.
  void updateStaffUsers(List<UserModel> staff) {
    final user = state.currentUser;
    if (user == null || !user.hasAdminAccess) return;

    final nextStaff = List<UserModel>.unmodifiable(staff);
    var nextActiveStaffId = state.activeStaffId;
    if (!user.isSysAdmin) {
      nextActiveStaffId = user.id;
    } else if (nextActiveStaffId.isEmpty ||
        (nextActiveStaffId != user.id &&
            !nextStaff.any((s) => s.id == nextActiveStaffId))) {
      nextActiveStaffId = user.id;
    }

    final nextState = state.copyWith(
      staffUsers: nextStaff,
      activeStaffId: nextActiveStaffId,
    );
    state = nextState.copyWith(activeTabId: _resolveValidTabId(nextState));
  }

  /// Updates RBAC role matrix in admin context and validates active tab.
  void updateRolesConfig(List<RoleModel> roles) {
    final user = state.currentUser;
    if (user == null || !user.hasAdminAccess) return;

    final deduped = List<RoleModel>.unmodifiable(RbacHelper.dedupeRoles(roles));
    final nextState = state.copyWith(rolesConfig: deduped);
    state = nextState.copyWith(activeTabId: _resolveValidTabId(nextState));
  }

  /// Switches simulated staff ID (restricted strictly to `ROLE_SYSADMIN`).
  Future<void> setActiveStaffId(String staffId) async {
    final user = state.currentUser;
    if (user == null) return;

    if (!state.isSysAdminUser) {
      final selfState = state.copyWith(activeStaffId: user.id);
      state = selfState.copyWith(activeTabId: _resolveValidTabId(selfState));
      return;
    }

    final trimmed = staffId.trim();
    if (trimmed.isEmpty) return;

    await ref.read(prefsServiceProvider).saveActiveStaffId(trimmed);
    if (!ref.mounted) return;

    final nextState = state.copyWith(activeStaffId: trimmed);
    state = nextState.copyWith(activeTabId: _resolveValidTabId(nextState));
  }

  /// Convenience delegate for checking an RBAC permission key.
  bool checkPermission(String permKey) => state.checkPermission(permKey);

  /// Convenience delegate for checking access to an admin tab.
  bool canAccessAdminTab(String tabId) => state.canAccessAdminTab(tabId);

  /// Switches to [tabId] if allowed by RBAC. Returns true if the tab changed or is active.
  bool selectTab(String tabId) {
    if (!state.canAccessAdminTab(tabId)) return false;
    if (state.activeTabId != tabId) {
      state = state.copyWith(activeTabId: tabId);
    }
    return true;
  }

  String _resolveValidTabId(AdminContextState target) {
    if (target.canAccessAdminTab(target.activeTabId)) {
      return target.activeTabId;
    }
    final allowed = target.allowedTabs;
    if (allowed.isNotEmpty) {
      return allowed.first.id;
    }
    return target.activeTabId;
  }
}

/// Primary Riverpod provider for Admin RBAC context & SysAdmin role simulator.
final adminContextProvider =
    NotifierProvider<AdminContextNotifier, AdminContextState>(
  AdminContextNotifier.new,
);
