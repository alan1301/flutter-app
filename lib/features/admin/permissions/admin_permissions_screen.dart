import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/permissions/create_role_sheet.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/permissions/widgets/permission_matrix_widgets.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Mobile-optimized RBAC Permissions Matrix screen.
class AdminPermissionsScreen extends ConsumerStatefulWidget {
  const AdminPermissionsScreen({super.key});

  @override
  ConsumerState<AdminPermissionsScreen> createState() =>
      _AdminPermissionsScreenState();
}

class _AdminPermissionsScreenState
    extends ConsumerState<AdminPermissionsScreen> {
  String? _selectedRoleId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final rolesState = ref.read(rolesProvider);
      if (!rolesState.hasLoaded && !rolesState.isLoading) {
        ref.read(rolesProvider.notifier).loadRoles();
      }
    });
  }

  RoleModel? _resolveSelectedRole(List<RoleModel> roles) {
    if (roles.isEmpty) return null;
    if (_selectedRoleId != null) {
      for (final r in roles) {
        if (r.id == _selectedRoleId) return r;
      }
    }
    return roles.first;
  }

  int _countEnabledPermissions(RoleModel role) {
    var count = 0;
    for (final key in PermissionKeys.all) {
      if (role.hasPermissionKey(key)) count++;
    }
    return count;
  }

  Future<void> _openCreateRole() async {
    final created = await showCreateRoleSheet(context);
    if (!mounted || created == null) return;
    setState(() => _selectedRoleId = created.id);
  }

  Future<void> _confirmResetFromServer() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          dialogCtx.tr('Khôi phục từ Server', 'Reset from Server'),
        ),
        content: Text(
          dialogCtx.tr(
            'Tải lại ma trận phân quyền mới nhất từ máy chủ? Mọi thay đổi chưa lưu sẽ bị hủy.',
            'Reload the latest permission matrix from the server? Any unsaved changes will be discarded.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(dialogCtx.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            key: const Key('perm_reset_dialog_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(dialogCtx.tr('Khôi phục', 'Reset')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await ref.read(rolesProvider.notifier).resetFromServer();
    if (!mounted) return;
    if (ok) {
      ToastHelper.info(
        context,
        context.tr(
          'Ma trận quyền đã được tải mới nhất từ máy chủ.',
          'Permission matrix reloaded from the server.',
        ),
        title: context.tr('Đã đồng bộ', 'Synced'),
      );
    } else {
      final err = ref.read(rolesProvider).errorMessage ??
          context.tr(
            'Không thể tải lại ma trận phân quyền.',
            'Unable to reload permission matrix.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Lỗi khôi phục', 'Reset failed'),
      );
    }
  }

  Future<void> _confirmDeleteRole(RoleModel role) async {
    final roleLabel = DomainL10n.roleName(
      role.name.isNotEmpty ? role.name : role.id,
      isEn: context.isEn,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          dialogCtx.tr('Xác nhận xóa vai trò', 'Confirm role deletion'),
        ),
        content: Text(
          dialogCtx.tr(
            'Bạn có chắc chắn muốn xóa vai trò "$roleLabel"? Thao tác sẽ bị từ chối nếu còn nhân sự đang sử dụng vai trò này.',
            'Are you sure you want to delete the role "$roleLabel"? This action will be rejected if any staff members still use this role.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(dialogCtx.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            key: const Key('confirm_delete_role_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(dialogCtx.tr('Xóa vai trò', 'Delete role')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(rolesProvider.notifier).deleteRole(role.id);
    if (!mounted) return;
    if (ok) {
      setState(() => _selectedRoleId = null);
      ToastHelper.info(
        context,
        context.tr(
          'Đã xóa vai trò "$roleLabel" khỏi hệ thống.',
          'Deleted role "$roleLabel" from the system.',
        ),
        title: context.tr('Đã xóa vai trò', 'Role deleted'),
      );
    } else {
      final err = ref.read(rolesProvider).errorMessage ??
          context.tr(
            'Không thể xóa vai trò này.',
            'Unable to delete this role.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Không thể xóa vai trò', 'Delete failed'),
      );
    }
  }

  Future<void> _savePermissions() async {
    final ok = await ref.read(rolesProvider.notifier).saveAllRoles();
    if (!mounted) return;
    if (ok) {
      ToastHelper.success(
        context,
        context.tr(
          'Ma trận quyền hạn đã lưu an toàn lên máy chủ.',
          'Permission matrix saved safely to the server.',
        ),
        title: context.tr('Cấu hình thành công', 'Saved'),
      );
    } else {
      final err = ref.read(rolesProvider).errorMessage ??
          context.tr(
            'Không thể lưu cấu hình phân quyền.',
            'Unable to save permission configuration.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Lưu cấu hình thất bại', 'Save failed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rolesState = ref.watch(rolesProvider);
    final adminRoles =
        ref.watch(adminContextProvider.select((s) => s.rolesConfig));

    final roles = rolesState.roles.isNotEmpty ? rolesState.roles : adminRoles;
    final selectedRole = _resolveSelectedRole(roles);
    final groups = DomainL10n.permissionGroups(isEn: context.isEn);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LuxuryRefreshIndicator(
        onRefresh: () =>
            ref.read(rolesProvider.notifier).loadRoles(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _buildActionsBar(rolesState),
            const SizedBox(height: 12),
            if (rolesState.isLoading && !rolesState.hasLoaded && roles.isEmpty)
              const LuxuryListShimmer(
                key: Key('admin_permissions_shimmer'),
                shrinkWrap: true,
                itemCount: 3,
                variant: LuxuryShimmerVariant.permission,
              )
            else if (rolesState.errorMessage != null && roles.isEmpty)
              LuxuryErrorRetryCard(
                key: const Key('admin_permissions_error'),
                buttonKey: const Key('admin_permissions_retry_btn'),
                title: context.tr(
                  'Không thể tải ma trận phân quyền',
                  'Unable to load permission matrix',
                ),
                message: rolesState.errorMessage!,
                onRetry: () =>
                    ref.read(rolesProvider.notifier).loadRoles(force: true),
              )
            else if (roles.isEmpty || selectedRole == null)
              LuxuryEmptyState(
                key: const Key('admin_permissions_empty'),
                icon: Icons.admin_panel_settings_outlined,
                title: context.tr(
                  'Chưa có cấu hình vai trò',
                  'No role configuration yet',
                ),
                description: context.tr(
                  'Chưa tải được danh sách vai trò phân quyền từ máy chủ.',
                  'Could not load the RBAC roles list from the server.',
                ),
                actionLabel: context.tr('Tải lại', 'Reload'),
                actionIcon: Icons.refresh_rounded,
                onAction: () =>
                    ref.read(rolesProvider.notifier).loadRoles(force: true),
              )
            else ...[
              PermissionRoleChipsBar(
                roles: roles,
                selectedRoleId: selectedRole.id,
                countEnabled: _countEnabledPermissions,
                onSelectRole: (id) => setState(() => _selectedRoleId = id),
              ),
              const SizedBox(height: 12),
              SelectedRoleSummaryCard(
                role: selectedRole,
                enabledCount: _countEnabledPermissions(selectedRole),
                totalCount: PermissionKeys.all.length,
                isSaving: rolesState.isSaving,
                onDelete: RolesNotifier.protectedSystemRoles.contains(
                  RbacHelper.normalizeRoleId(selectedRole.id),
                )
                    ? null
                    : () => _confirmDeleteRole(selectedRole),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < groups.length; i++) ...[
                PermissionGroupCard(
                  group: groups[i],
                  role: selectedRole,
                  isDisabled: rolesState.isSaving,
                  onToggle: (permKey) => ref
                      .read(rolesProvider.notifier)
                      .togglePermission(selectedRole.id, permKey),
                ),
                if (i < groups.length - 1) const SizedBox(height: 12),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionsBar(RolesState rolesState) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'Ma Trận Phân Quyền RBAC',
                    'RBAC Permissions Matrix',
                  ),
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (rolesState.hasUnsavedChanges)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    context.tr('Chưa lưu', 'Unsaved'),
                    style: const TextStyle(
                      color: AppColors.warningDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('perm_create_role_btn'),
                  onPressed: rolesState.isSaving ? null : _openCreateRole,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.goldDark,
                    side: const BorderSide(color: AppColors.goldPrimary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: Text(
                    context.tr('Tạo Vai Trò Mới', 'New Role'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('perm_reset_server_btn'),
                  onPressed: rolesState.isSaving || rolesState.isRefreshing
                      ? null
                      : _confirmResetFromServer,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navyDark,
                    side: const BorderSide(color: AppColors.borderColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: Text(
                    context.tr('Khôi phục từ Server', 'Reset from Server'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LuxuryButton(
            key: const Key('perm_save_btn'),
            label: context.tr('Lưu Cấu Hình', 'Save Changes'),
            icon: Icons.save_rounded,
            variant: LuxuryButtonVariant.gold,
            isSmall: true,
            fullWidth: true,
            isLoading: rolesState.isSaving,
            onPressed: rolesState.roles.isEmpty ? null : _savePermissions,
          ),
        ],
      ),
    );
  }
}
