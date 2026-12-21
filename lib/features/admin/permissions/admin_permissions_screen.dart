import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        title: const Text('Khôi phục từ Server'),
        content: const Text(
          'Tải lại ma trận phân quyền mới nhất từ máy chủ? Mọi thay đổi chưa lưu sẽ bị hủy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('perm_reset_dialog_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Khôi phục'),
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
        'Ma trận quyền đã được tải mới nhất từ máy chủ.',
        title: 'Đã đồng bộ',
      );
    } else {
      final err = ref.read(rolesProvider).errorMessage ??
          'Không thể tải lại ma trận phân quyền.';
      ToastHelper.error(context, err, title: 'Lỗi khôi phục');
    }
  }

  Future<void> _confirmDeleteRole(RoleModel role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận xóa vai trò'),
        content: Text(
          'Bạn có chắc chắn muốn xóa vai trò "${role.name}"? '
          'Thao tác sẽ bị từ chối nếu còn nhân sự đang sử dụng vai trò này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm_delete_role_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Xóa vai trò'),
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
        'Đã xóa vai trò "${role.name}" khỏi hệ thống.',
        title: 'Đã xóa vai trò',
      );
    } else {
      final err =
          ref.read(rolesProvider).errorMessage ?? 'Không thể xóa vai trò này.';
      ToastHelper.error(context, err, title: 'Không thể xóa vai trò');
    }
  }

  Future<void> _savePermissions() async {
    final ok = await ref.read(rolesProvider.notifier).saveAllRoles();
    if (!mounted) return;
    if (ok) {
      ToastHelper.success(
        context,
        'Ma trận quyền hạn đã lưu an toàn lên máy chủ.',
        title: 'Cấu hình thành công',
      );
    } else {
      final err = ref.read(rolesProvider).errorMessage ??
          'Không thể lưu cấu hình phân quyền.';
      ToastHelper.error(context, err, title: 'Lưu cấu hình thất bại');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rolesState = ref.watch(rolesProvider);
    final adminRoles =
        ref.watch(adminContextProvider.select((s) => s.rolesConfig));

    final roles = rolesState.roles.isNotEmpty ? rolesState.roles : adminRoles;
    final selectedRole = _resolveSelectedRole(roles);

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
                title: 'Không thể tải ma trận phân quyền',
                message: rolesState.errorMessage!,
                onRetry: () =>
                    ref.read(rolesProvider.notifier).loadRoles(force: true),
              )
            else if (roles.isEmpty || selectedRole == null)
              LuxuryEmptyState(
                key: const Key('admin_permissions_empty'),
                icon: Icons.admin_panel_settings_outlined,
                title: 'Chưa có cấu hình vai trò',
                description:
                    'Chưa tải được danh sách vai trò phân quyền từ máy chủ.',
                actionLabel: 'Tải lại',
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
              for (var i = 0; i < kPermissionGroups.length; i++) ...[
                PermissionGroupCard(
                  group: kPermissionGroups[i],
                  role: selectedRole,
                  isDisabled: rolesState.isSaving,
                  onToggle: (permKey) => ref
                      .read(rolesProvider.notifier)
                      .togglePermission(selectedRole.id, permKey),
                ),
                if (i < kPermissionGroups.length - 1)
                  const SizedBox(height: 12),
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
              const Expanded(
                child: Text(
                  'Ma Trận Phân Quyền RBAC',
                  style: TextStyle(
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
                  child: const Text(
                    'Chưa lưu',
                    style: TextStyle(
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
                  label: const Text(
                    'Tạo Vai Trò Mới',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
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
                  label: const Text(
                    'Khôi phục từ Server',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LuxuryButton(
            key: const Key('perm_save_btn'),
            label: 'Lưu Cấu Hình',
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
