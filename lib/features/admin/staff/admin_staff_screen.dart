import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_form_sheet.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/widgets/staff_card.dart';
import 'package:hotel_mobile_app/features/admin/staff/widgets/staff_filter_and_summary.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Admin Staff Management screen for creating, editing, locking, and deleting staff accounts.
class AdminStaffScreen extends ConsumerStatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  ConsumerState<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends ConsumerState<AdminStaffScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _roleFilter = 'ALL';
  String _statusFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final staffState = ref.read(staffProvider);
      if (!staffState.hasLoaded && !staffState.isLoading) {
        ref.read(staffProvider.notifier).loadStaff();
      }
      final rolesState = ref.read(rolesProvider);
      if (!rolesState.hasLoaded && !rolesState.isLoading) {
        ref.read(rolesProvider.notifier).loadRoles();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UserModel> _applyFilters(List<UserModel> staffUsers) {
    final q = _searchQuery.trim().toLowerCase();
    final normFilterRole = RbacHelper.normalizeRoleId(_roleFilter);

    return staffUsers.where((s) {
      final matchesSearch = q.isEmpty ||
          s.displayName.toLowerCase().contains(q) ||
          s.fullName.toLowerCase().contains(q) ||
          s.username.toLowerCase().contains(q) ||
          (s.email?.toLowerCase().contains(q) ?? false) ||
          (s.phone?.toLowerCase().contains(q) ?? false) ||
          s.id.toLowerCase().contains(q);

      if (!matchesSearch) return false;
      if (_statusFilter == 'active' && s.isLocked) return false;
      if (_statusFilter == 'locked' && !s.isLocked) return false;
      if (_roleFilter == 'ALL') return true;

      final primaryNorm = RbacHelper.normalizeRoleId(s.normalizedRoleId);
      if (primaryNorm == normFilterRole) return true;
      return s.roles.any(
        (r) => RbacHelper.normalizeRoleId(r) == normFilterRole,
      );
    }).toList(growable: false);
  }

  RoleModel _resolveRoleForStaff(UserModel staff, List<RoleModel> roles) {
    final primaryNorm = RbacHelper.normalizeRoleId(staff.normalizedRoleId);
    final staffRolesNorm = staff.roles
        .map(RbacHelper.normalizeRoleId)
        .where((r) => r.isNotEmpty)
        .toSet();

    for (final role in roles) {
      final normId = RbacHelper.normalizeRoleId(role.id);
      if (normId == primaryNorm || staffRolesNorm.contains(normId)) {
        return role;
      }
    }

    return RoleModel(
      id: primaryNorm,
      name: staff.roleName.isNotEmpty ? staff.roleName : primaryNorm,
      badgeColor: '#64748b',
    );
  }

  Future<void> _handleToggleStatus(UserModel staff) async {
    if (staff.isSysAdmin) return;
    final willLock = !staff.isLocked;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          willLock
              ? context.tr('Xác nhận khóa tài khoản', 'Confirm lock account')
              : context.tr('Xác nhận mở khóa', 'Confirm unlock account'),
        ),
        content: Text(
          willLock
              ? context.tr(
                  'Bạn có chắc chắn muốn tạm khóa tài khoản ${staff.displayName}?',
                  'Are you sure you want to lock ${staff.displayName}\'s account?',
                )
              : context.tr(
                  'Bạn có chắc chắn muốn mở khóa tài khoản ${staff.displayName}?',
                  'Are you sure you want to unlock ${staff.displayName}\'s account?',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(context.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            key: const Key('confirm_toggle_staff_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor:
                  willLock ? AppColors.danger : AppColors.success,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(
              willLock
                  ? context.tr('Khóa tài khoản', 'Lock account')
                  : context.tr('Mở khóa', 'Unlock'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final updated =
        await ref.read(staffProvider.notifier).toggleStaffStatus(staff);
    if (!mounted) return;
    if (updated != null) {
      ToastHelper.info(
        context,
        updated.isLocked
            ? context.tr(
                'Đã tạm khóa tài khoản ${updated.displayName}.',
                'Locked account ${updated.displayName}.',
              )
            : context.tr(
                'Đã mở khóa tài khoản ${updated.displayName}.',
                'Unlocked account ${updated.displayName}.',
              ),
        title: context.tr(
          'Đổi trạng thái tài khoản',
          'Account status updated',
        ),
      );
    } else {
      final err = ref.read(staffProvider).errorMessage ??
          context.tr(
            'Không thể thay đổi trạng thái tài khoản này.',
            'Unable to update this account status.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Thao tác bị từ chối', 'Action denied'),
      );
    }
  }

  Future<void> _confirmAndDeleteStaff(UserModel staff) async {
    if (staff.isSysAdmin) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(context.tr('Xác nhận xóa nhân sự', 'Confirm delete staff')),
        content: Text(
          context.tr(
            'Bạn có chắc chắn muốn xóa tài khoản nhân viên ${staff.displayName} khỏi hệ thống?',
            'Are you sure you want to remove ${staff.displayName}?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(context.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            key: const Key('staff_delete_dialog_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(context.tr('Xóa nhân sự', 'Delete staff')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = await ref.read(staffProvider.notifier).deleteStaff(staff);
    if (!mounted) return;
    if (ok) {
      ToastHelper.info(
        context,
        context.tr(
          'Đã gỡ bỏ tài khoản ${staff.displayName}.',
          'Removed account ${staff.displayName}.',
        ),
        title: context.tr('Đã xóa nhân sự', 'Staff deleted'),
      );
    } else {
      final err = ref.read(staffProvider).errorMessage ??
          context.tr(
            'Không thể xóa tài khoản nhân sự này.',
            'Unable to delete this staff account.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Thao tác bị từ chối', 'Action denied'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminCtx = ref.watch(adminContextProvider);
    final staffState = ref.watch(staffProvider);
    final rolesFromProvider = ref.watch(rolesProvider.select((s) => s.roles));

    final roles = rolesFromProvider.isNotEmpty
        ? rolesFromProvider
        : adminCtx.rolesConfig;
    final staffList = staffState.staffUsers.isNotEmpty || staffState.hasLoaded
        ? staffState.staffUsers
        : adminCtx.staffUsers;

    final canManageStaff = adminCtx.checkPermission(PermissionKeys.manageStaff);
    final filtered = _applyFilters(staffList);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManageStaff
          ? FloatingActionButton.extended(
              key: const Key('admin_staff_add_fab'),
              backgroundColor: AppColors.goldPrimary,
              foregroundColor: AppColors.textOnGold,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(
                context.tr('Thêm Nhân Viên', 'Add Staff'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () => showStaffFormSheet(context),
            )
          : null,
      body: LuxuryRefreshIndicator(
        onRefresh: () =>
            ref.read(adminNotificationsProvider.notifier).manualSync(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
          children: [
            StaffSummaryBar(
              totalCount: staffList.length,
              activeCount: staffList.where((u) => !u.isLocked).length,
              lockedCount: staffList.where((u) => u.isLocked).length,
            ),
            const SizedBox(height: 12),
            StaffFilterBar(
              roles: roles,
              searchController: _searchController,
              searchQuery: _searchQuery,
              roleFilter: _roleFilter,
              statusFilter: _statusFilter,
              onSearchChanged: (val) => setState(() => _searchQuery = val),
              onClearSearch: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              onRoleFilterChanged: (val) => setState(() => _roleFilter = val),
              onStatusFilterChanged: (val) =>
                  setState(() => _statusFilter = val),
            ),
            const SizedBox(height: 14),
            if (staffState.isLoading && !staffState.hasLoaded && staffList.isEmpty)
              const LuxuryListShimmer(
                key: Key('admin_staff_shimmer'),
                shrinkWrap: true,
                variant: LuxuryShimmerVariant.staff,
              )
            else if (staffState.errorMessage != null && staffList.isEmpty)
              LuxuryErrorRetryCard(
                key: const Key('admin_staff_error'),
                buttonKey: const Key('admin_staff_retry_btn'),
                title: context.tr(
                  'Không thể tải danh sách nhân sự',
                  'Unable to load staff list',
                ),
                message: staffState.errorMessage!,
                onRetry: () =>
                    ref.read(staffProvider.notifier).loadStaff(force: true),
              )
            else if (filtered.isEmpty)
              EmptyStaffCard(
                hasFilters: _searchQuery.trim().isNotEmpty ||
                    _roleFilter != 'ALL' ||
                    _statusFilter != 'ALL',
                onClearFilters: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _roleFilter = 'ALL';
                    _statusFilter = 'ALL';
                  });
                },
              )
            else
              for (var i = 0; i < filtered.length; i++) ...[
                StaffCard(
                  staff: filtered[i],
                  role: _resolveRoleForStaff(filtered[i], roles),
                  canManageStaff: canManageStaff,
                  callerIsSysAdmin: adminCtx.isSysAdminUser,
                  isBusy: staffState.isBusy(filtered[i].id),
                  onEdit: () =>
                      showStaffFormSheet(context, staffToEdit: filtered[i]),
                  onToggleStatus: () => _handleToggleStatus(filtered[i]),
                  onDelete: () => _confirmAndDeleteStaff(filtered[i]),
                ),
                if (i < filtered.length - 1) const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
