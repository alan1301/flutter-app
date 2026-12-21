import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Role-based access control utilities for evaluating roles, permissions, and tab access.
abstract final class RbacHelper {
  static const List<String> canonicalRoleOrder = [
    'ROLE_SYSADMIN',
    'ROLE_ADMIN',
    'ROLE_MANAGER',
    'ROLE_RECEPTIONIST',
    'ROLE_CASHIER',
    'ROLE_HOUSEKEEPING',
    'ROLE_USER',
  ];

  /// Normalizes any raw role string into canonical `ROLE_<NAME>` uppercase format.
  static String normalizeRoleId(String? roleId) {
    if (roleId == null) return '';
    final cleaned = roleId
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (cleaned.isEmpty) return '';
    return cleaned.startsWith('ROLE_') ? cleaned : 'ROLE_$cleaned';
  }

  /// Deduplicates roles by canonical ID, preferring `ROLE_`-prefixed definitions,
  /// merging permission maps, and sorting by [canonicalRoleOrder].
  static List<RoleModel> dedupeRoles(List<RoleModel> roles) {
    final byCanonicalId = <String, _DedupeEntry>{};

    for (var i = 0; i < roles.length; i++) {
      final role = roles[i];
      final rawId = role.id;
      if (rawId.trim().isEmpty) continue;
      final canonicalId = normalizeRoleId(rawId);
      if (canonicalId.isEmpty) continue;

      final isPrefixed = rawId.startsWith('ROLE_');
      final existing = byCanonicalId[canonicalId];
      if (existing == null) {
        byCanonicalId[canonicalId] = _DedupeEntry(
          role: role.copyWith(id: canonicalId),
          isPrefixed: isPrefixed,
          order: i,
        );
        continue;
      }

      if (!existing.isPrefixed && isPrefixed) {
        final mergedPermissions = <String, bool>{
          ...existing.role.permissions,
          ...role.permissions,
        };
        byCanonicalId[canonicalId] = _DedupeEntry(
          role: role.copyWith(
            id: canonicalId,
            permissions: mergedPermissions,
          ),
          isPrefixed: true,
          order: existing.order,
        );
      } else {
        final mergedPermissions = <String, bool>{
          ...role.permissions,
          ...existing.role.permissions,
        };
        existing.role = existing.role.copyWith(permissions: mergedPermissions);
      }
    }

    final entries = byCanonicalId.values.toList()
      ..sort((a, b) {
        final idxA = canonicalRoleOrder.indexOf(a.role.id);
        final idxB = canonicalRoleOrder.indexOf(b.role.id);
        if (idxA != -1 && idxB != -1) return idxA.compareTo(idxB);
        if (idxA != -1) return -1;
        if (idxB != -1) return 1;
        return a.order.compareTo(b.order);
      });

    return entries.map((e) => e.role).toList(growable: false);
  }

  /// Checks whether [user] holds [permKey] according to [rolesConfig] and fallback user permissions.
  static bool hasPermission(
    UserModel? user,
    List<RoleModel> rolesConfig,
    String permKey,
  ) {
    if (user == null) return false;

    final normPrimaryRoleId = normalizeRoleId(user.roleId);
    final normUserRoles = user.roles
        .map(normalizeRoleId)
        .where((r) => r.isNotEmpty)
        .toSet();

    RoleModel? matchedRole;
    if (normPrimaryRoleId.isNotEmpty) {
      for (final r in rolesConfig) {
        if (normalizeRoleId(r.id) == normPrimaryRoleId) {
          matchedRole = r;
          break;
        }
      }
    }
    if (matchedRole == null && normUserRoles.isNotEmpty) {
      for (final r in rolesConfig) {
        if (normUserRoles.contains(normalizeRoleId(r.id))) {
          matchedRole = r;
          break;
        }
      }
    }

    if (matchedRole != null && matchedRole.permissions.containsKey(permKey)) {
      return matchedRole.permissions[permKey] == true;
    }
    if (user.effectivePermissions.containsKey(permKey)) {
      return user.effectivePermissions[permKey] == true;
    }
    if (user.customPermissions.containsKey(permKey)) {
      return user.customPermissions[permKey] == true;
    }
    return false;
  }

  /// Checks access to an admin navigation tab using the [checkPermission] callback.
  static bool canAccessAdminTab(
    String tabId,
    bool Function(String permKey) checkPermission,
  ) {
    return switch (tabId) {
      AdminTabIds.dashboard =>
        checkPermission(PermissionKeys.viewKpi) ||
            checkPermission(PermissionKeys.viewRevenue),
      AdminTabIds.roomsManagement =>
        checkPermission(PermissionKeys.manageRooms) ||
            checkPermission(PermissionKeys.roomCheckinCheckout) ||
            checkPermission(PermissionKeys.roomCleaning),
      AdminTabIds.bookingsManagement =>
        checkPermission(PermissionKeys.manageBookings),
      AdminTabIds.customersManagement =>
        checkPermission(PermissionKeys.viewCustomers) ||
            checkPermission(PermissionKeys.manageCustomers) ||
            checkPermission(PermissionKeys.manageCustomerTier),
      AdminTabIds.sagaMonitor =>
        checkPermission(PermissionKeys.manageBookings) ||
            checkPermission(PermissionKeys.configPermissions),
      AdminTabIds.financialLedger =>
        checkPermission(PermissionKeys.manageFinances),
      AdminTabIds.usersManagement =>
        checkPermission(PermissionKeys.viewStaff) ||
            checkPermission(PermissionKeys.manageStaff),
      AdminTabIds.permissionsConfig =>
        checkPermission(PermissionKeys.configPermissions),
      _ => false,
    };
  }

  /// Convenience check combining [UserModel.hasAdminAccess] and [canAccessAdminTab].
  static bool canAccessAdminTabForUser(
    String tabId,
    UserModel? user,
    List<RoleModel> rolesConfig,
  ) {
    if (user == null || !user.hasAdminAccess || user.isLocked) {
      return false;
    }
    return canAccessAdminTab(
      tabId,
      (permKey) => hasPermission(user, rolesConfig, permKey),
    );
  }
}

class _DedupeEntry {
  _DedupeEntry({
    required this.role,
    required this.isPrefixed,
    required this.order,
  });

  RoleModel role;
  final bool isPrefixed;
  final int order;
}
