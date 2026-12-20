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
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Mobile-optimized RBAC Permissions Matrix screen matching `PermissionsView.jsx`.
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
          'Bạn có chắc chắn muốn xóa vai trò "${role.name}" (${role.id})? '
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
        'Đã xóa vai trò ${role.id} khỏi hệ thống.',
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
        onRefresh: () => ref.read(rolesProvider.notifier).loadRoles(force: true),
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
              _EmptyRolesCard(
                onRetry: () =>
                    ref.read(rolesProvider.notifier).loadRoles(force: true),
              )
            else ...[
              _RoleChipsBar(
                roles: roles,
                selectedRoleId: selectedRole.id,
                countEnabled: _countEnabledPermissions,
                onSelectRole: (id) => setState(() => _selectedRoleId = id),
              ),
              const SizedBox(height: 12),
              _SelectedRoleSummaryCard(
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
                _PermissionGroupCard(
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

class _RoleChipsBar extends StatelessWidget {
  const _RoleChipsBar({
    required this.roles,
    required this.selectedRoleId,
    required this.countEnabled,
    required this.onSelectRole,
  });

  final List<RoleModel> roles;
  final String selectedRoleId;
  final int Function(RoleModel role) countEnabled;
  final ValueChanged<String> onSelectRole;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final role in roles) ...[
            Builder(
              builder: (context) {
                final isSelected = role.id == selectedRoleId;
                final badgeColor = AppColors.parseHexColor(role.badgeColor);
                final foreground = badgeColor.computeLuminance() > 0.62
                    ? AppColors.navyDark
                    : Colors.white;
                final enabledCount = countEnabled(role);

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: Key('perm_role_chip_${role.id}'),
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => onSelectRole(role.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? badgeColor
                            : AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: isSelected
                              ? badgeColor
                              : badgeColor.withValues(alpha: 0.45),
                          width: isSelected ? 1.5 : 1.2,
                        ),
                        boxShadow: [
                          if (isSelected)
                            BoxShadow(
                              color: badgeColor.withValues(alpha: 0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isSelected ? foreground : badgeColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            role.name.isNotEmpty ? role.name : role.id,
                            style: TextStyle(
                              color: isSelected
                                  ? foreground
                                  : AppColors.navyDark,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? foreground.withValues(alpha: 0.18)
                                  : badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '$enabledCount/${PermissionKeys.all.length}',
                              style: TextStyle(
                                color: isSelected ? foreground : badgeColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectedRoleSummaryCard extends StatelessWidget {
  const _SelectedRoleSummaryCard({
    required this.role,
    required this.enabledCount,
    required this.totalCount,
    this.isSaving = false,
    this.onDelete,
  });

  final RoleModel role;
  final int enabledCount;
  final int totalCount;
  final bool isSaving;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final badgeColor = AppColors.parseHexColor(role.badgeColor);
    final foreground = badgeColor.computeLuminance() > 0.62
        ? AppColors.navyDark
        : Colors.white;

    return Container(
      key: Key('perm_selected_role_card_${role.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.navyDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    role.name.isNotEmpty ? role.name : role.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  role.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$enabledCount/$totalCount quyền',
                style: const TextStyle(
                  color: AppColors.goldLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  role.description.trim().isNotEmpty
                      ? role.description
                      : 'Cấu hình quyền truy cập chi tiết cho vai trò ${role.name}.',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                  ),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  key: Key('delete_role_btn_${role.id}'),
                  tooltip: 'Xóa vai trò tùy chỉnh',
                  onPressed: isSaving ? null : onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PermissionGroupCard extends StatelessWidget {
  const _PermissionGroupCard({
    required this.group,
    required this.role,
    required this.isDisabled,
    required this.onToggle,
  });

  final PermissionGroup group;
  final RoleModel role;
  final bool isDisabled;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            decoration: const BoxDecoration(
              color: AppColors.backgroundLight,
              border: Border(bottom: BorderSide(color: AppColors.borderColor)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.account_tree_outlined,
                  size: 16,
                  color: AppColors.goldDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    group.groupName,
                    style: const TextStyle(
                      color: AppColors.navyDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < group.permissions.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                indent: 14,
                endIndent: 14,
                color: AppColors.borderColor,
              ),
            _buildPermissionSwitch(group.permissions[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildPermissionSwitch(PermissionItem perm) {
    final enabled = role.hasPermissionKey(perm.key);
    return SwitchListTile(
      key: Key('perm_switch_${role.id}_${perm.key}'),
      value: enabled,
      activeThumbColor: AppColors.goldPrimary,
      activeTrackColor: AppColors.goldPrimary.withValues(alpha: 0.35),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      title: Text(
        perm.label,
        style: const TextStyle(
          color: AppColors.navyDark,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        perm.description,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
      ),
      onChanged: isDisabled ? null : (_) => onToggle(perm.key),
    );
  }
}

class _EmptyRolesCard extends StatelessWidget {
  const _EmptyRolesCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.admin_panel_settings_outlined,
            size: 42,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          const Text(
            'Chưa tải được cấu hình vai trò',
            style: TextStyle(
              color: AppColors.navyDark,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Tải lại từ Server'),
          ),
        ],
      ),
    );
  }
}
