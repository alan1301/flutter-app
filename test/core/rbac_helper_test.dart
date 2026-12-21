import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

void main() {
  group('kPermissionGroups', () {
    test('contains exactly 6 groups and 16 unique permission keys', () {
      expect(kPermissionGroups.length, 6);

      final keys = kPermissionGroups
          .expand((g) => g.permissions)
          .map((p) => p.key)
          .toList();

      expect(keys.length, 16);
      expect(keys.toSet().length, 16);
      expect(keys, containsAll(PermissionKeys.all));
    });
  });

  group('RbacHelper.normalizeRoleId', () {
    test('handles null, blank, lowercase, symbols, and ROLE_ prefix', () {
      expect(RbacHelper.normalizeRoleId(null), '');
      expect(RbacHelper.normalizeRoleId('   '), '');
      expect(RbacHelper.normalizeRoleId('admin'), 'ROLE_ADMIN');
      expect(RbacHelper.normalizeRoleId('ROLE_ADMIN'), 'ROLE_ADMIN');
      expect(RbacHelper.normalizeRoleId('role_manager'), 'ROLE_MANAGER');
      expect(
        RbacHelper.normalizeRoleId('  receptionist - lead! '),
        'ROLE_RECEPTIONIST_LEAD',
      );
      expect(RbacHelper.normalizeRoleId('___'), '');
    });
  });

  group('RbacHelper.dedupeRoles', () {
    test('merges legacy and prefixed roles, prefers ROLE_, and sorts canonically', () {
      final roles = [
        const RoleModel(
          id: 'ROLE_USER',
          name: 'User',
          permissions: {'create_booking': true},
        ),
        const RoleModel(
          id: 'admin',
          name: 'Legacy Admin',
          permissions: {'view_kpi': true, 'manage_rooms': false},
        ),
        const RoleModel(
          id: 'ROLE_ADMIN',
          name: 'Giám Đốc',
          permissions: {'manage_rooms': true, 'view_revenue': true},
        ),
        const RoleModel(
          id: 'CUSTOM_AUDITOR',
          name: 'Auditor',
          permissions: {'view_revenue': true},
        ),
        const RoleModel(
          id: 'ROLE_SYSADMIN',
          name: 'SysAdmin',
          permissions: {'config_permissions': true},
        ),
      ];

      final deduped = RbacHelper.dedupeRoles(roles);

      expect(
        deduped.map((r) => r.id).toList(),
        [
          'ROLE_SYSADMIN',
          'ROLE_ADMIN',
          'ROLE_USER',
          'ROLE_CUSTOM_AUDITOR',
        ],
      );

      final adminRole = deduped.firstWhere((r) => r.id == 'ROLE_ADMIN');
      expect(adminRole.name, 'Giám Đốc');
      expect(adminRole.permissions['view_kpi'], isTrue);
      expect(adminRole.permissions['manage_rooms'], isTrue);
      expect(adminRole.permissions['view_revenue'], isTrue);
    });
  });

  group('RbacHelper.hasPermission', () {
    final rolesConfig = [
      const RoleModel(
        id: 'ROLE_RECEPTIONIST',
        name: 'Lễ Tân',
        permissions: {
          PermissionKeys.viewKpi: true,
          PermissionKeys.roomCheckinCheckout: true,
          PermissionKeys.manageBookings: true,
          PermissionKeys.manageFinances: true,
          PermissionKeys.cancelBooking: false,
          PermissionKeys.manageRooms: false,
        },
      ),
      const RoleModel(
        id: 'ROLE_HOUSEKEEPING',
        name: 'Buồng Phòng',
        permissions: {
          PermissionKeys.roomCleaning: true,
          PermissionKeys.manageRooms: false,
        },
      ),
    ];

    test('returns false for null user', () {
      expect(
        RbacHelper.hasPermission(null, rolesConfig, PermissionKeys.viewKpi),
        isFalse,
      );
    });

    test('resolves permission from rolesConfig including legacy unprefixed roleId', () {
      const receptionist = UserModel(
        id: 'NV-1',
        username: 'letan01',
        roleId: 'receptionist',
        roles: ['ROLE_RECEPTIONIST'],
      );

      expect(
        RbacHelper.hasPermission(
          receptionist,
          rolesConfig,
          PermissionKeys.roomCheckinCheckout,
        ),
        isTrue,
      );
      expect(
        RbacHelper.hasPermission(
          receptionist,
          rolesConfig,
          PermissionKeys.cancelBooking,
        ),
        isFalse,
      );
    });

    test('falls back to effectivePermissions and customPermissions when roleConfig lacks key', () {
      const user = UserModel(
        id: 'NV-2',
        username: 'staff02',
        roleId: 'ROLE_UNKNOWN',
        effectivePermissions: {PermissionKeys.viewRevenue: true},
        customPermissions: {PermissionKeys.manageStaff: true},
      );

      expect(
        RbacHelper.hasPermission(user, rolesConfig, PermissionKeys.viewRevenue),
        isTrue,
      );
      expect(
        RbacHelper.hasPermission(user, rolesConfig, PermissionKeys.manageStaff),
        isTrue,
      );
      expect(
        RbacHelper.hasPermission(user, rolesConfig, PermissionKeys.manageRooms),
        isFalse,
      );
    });
  });

  group('RbacHelper.canAccessAdminTab', () {
    test('evaluates all 6 admin tabs accurately', () {
      expect(
        RbacHelper.canAccessAdminTab(
          AdminTabIds.dashboard,
          (k) => k == PermissionKeys.viewRevenue,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTab(
          AdminTabIds.roomsManagement,
          (k) => k == PermissionKeys.roomCleaning,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTab(
          AdminTabIds.bookingsManagement,
          (k) => k == PermissionKeys.manageBookings,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTab(
          AdminTabIds.financialLedger,
          (k) => k == PermissionKeys.manageFinances,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTab(
          AdminTabIds.usersManagement,
          (k) => k == PermissionKeys.viewStaff,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTab(
          AdminTabIds.permissionsConfig,
          (k) => k == PermissionKeys.configPermissions,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTab('unknown-tab', (_) => true),
        isFalse,
      );
    });

    test('canAccessAdminTabForUser denies customer and locked staff accounts', () {
      const rolesConfig = [
        RoleModel(
          id: 'ROLE_HOUSEKEEPING',
          name: 'Buồng Phòng',
          permissions: {PermissionKeys.roomCleaning: true},
        ),
        RoleModel(
          id: 'ROLE_USER',
          name: 'Khách',
          permissions: {PermissionKeys.viewKpi: true},
        ),
      ];

      const customer = UserModel(
        id: 'U-1',
        username: 'guest',
        roleId: 'ROLE_USER',
        roles: ['ROLE_USER'],
      );
      const lockedHousekeeping = UserModel(
        id: 'NV-3',
        username: 'hk1',
        roleId: 'ROLE_HOUSEKEEPING',
        roles: ['ROLE_HOUSEKEEPING'],
        active: false,
        status: 'locked',
      );
      const activeHousekeeping = UserModel(
        id: 'NV-4',
        username: 'hk2',
        roleId: 'ROLE_HOUSEKEEPING',
        roles: ['ROLE_HOUSEKEEPING'],
        active: true,
        status: 'active',
      );

      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.dashboard,
          customer,
          rolesConfig,
        ),
        isFalse,
      );
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.roomsManagement,
          lockedHousekeeping,
          rolesConfig,
        ),
        isFalse,
      );
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.roomsManagement,
          activeHousekeeping,
          rolesConfig,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.financialLedger,
          activeHousekeeping,
          rolesConfig,
        ),
        isFalse,
      );
    });

    test('hides sagaMonitor and grants auditLogs exclusively to ROLE_SYSADMIN', () {
      const rolesConfig = [
        RoleModel(
          id: 'ROLE_SYSADMIN',
          name: 'SysAdmin',
          permissions: {PermissionKeys.configPermissions: true},
        ),
        RoleModel(
          id: 'ROLE_ADMIN',
          name: 'Admin',
          permissions: {PermissionKeys.manageBookings: true},
        ),
        RoleModel(
          id: 'ROLE_RECEPTION',
          name: 'Reception',
          permissions: {PermissionKeys.manageBookings: true},
        ),
        RoleModel(
          id: 'ROLE_ACCOUNTANT',
          name: 'Accountant',
          permissions: {PermissionKeys.manageFinances: true},
        ),
      ];

      const sysAdmin = UserModel(
        id: 'NV-1',
        username: 'sys',
        roleId: 'ROLE_SYSADMIN',
        roles: ['ROLE_SYSADMIN'],
      );
      const adminUser = UserModel(
        id: 'NV-2',
        username: 'adm',
        roleId: 'ROLE_ADMIN',
        roles: ['ROLE_ADMIN'],
      );
      const reception = UserModel(
        id: 'NV-3',
        username: 'rec',
        roleId: 'ROLE_RECEPTION',
        roles: ['ROLE_RECEPTION'],
      );
      const accountant = UserModel(
        id: 'NV-4',
        username: 'acc',
        roleId: 'ROLE_ACCOUNTANT',
        roles: ['ROLE_ACCOUNTANT'],
      );

      for (final u in [sysAdmin, adminUser, reception, accountant]) {
        expect(
          RbacHelper.canAccessAdminTabForUser(
            AdminTabIds.sagaMonitor,
            u,
            rolesConfig,
          ),
          isFalse,
        );
      }
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.auditLogs,
          sysAdmin,
          rolesConfig,
        ),
        isTrue,
      );
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.auditLogs,
          adminUser,
          rolesConfig,
        ),
        isFalse,
      );
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.auditLogs,
          reception,
          rolesConfig,
        ),
        isFalse,
      );
      expect(
        RbacHelper.canAccessAdminTabForUser(
          AdminTabIds.auditLogs,
          accountant,
          rolesConfig,
        ),
        isFalse,
      );
    });
  });
}
