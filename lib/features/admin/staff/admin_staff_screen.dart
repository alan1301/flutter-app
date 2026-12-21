import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_form_sheet.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Admin Staff Management screen for creating, editing, locking, and deleting staff accounts.
class AdminStaffScreen extends ConsumerStatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  ConsumerState<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends ConsumerState<AdminStaffScreen> {
  static const List<({String value, String label})> _statusChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: 'active', label: 'Hoạt động'),
    (value: 'locked', label: 'Đã khóa'),
  ];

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
        title: Text(willLock ? 'Xác nhận khóa tài khoản' : 'Xác nhận mở khóa'),
        content: Text(
          willLock
              ? 'Bạn có chắc chắn muốn tạm khóa tài khoản ${staff.displayName}?'
              : 'Bạn có chắc chắn muốn mở khóa tài khoản ${staff.displayName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm_toggle_staff_ok_btn'),
            style: FilledButton.styleFrom(
              backgroundColor:
                  willLock ? AppColors.danger : AppColors.success,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(willLock ? 'Khóa tài khoản' : 'Mở khóa'),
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
            ? 'Đã tạm khóa tài khoản ${updated.displayName}.'
            : 'Đã mở khóa tài khoản ${updated.displayName}.',
        title: 'Đổi trạng thái tài khoản',
      );
    } else {
      final err = ref.read(staffProvider).errorMessage ??
          'Không thể thay đổi trạng thái tài khoản này.';
      ToastHelper.error(context, err, title: 'Thao tác bị từ chối');
    }
  }

  Future<void> _confirmAndDeleteStaff(UserModel staff) async {
    if (staff.isSysAdmin) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận xóa nhân sự'),
        content: Text(
          'Bạn có chắc chắn muốn xóa tài khoản nhân viên ${staff.displayName} khỏi hệ thống?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('staff_delete_dialog_ok_btn'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Xóa nhân sự'),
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
        'Đã gỡ bỏ tài khoản ${staff.displayName}.',
        title: 'Đã xóa nhân sự',
      );
    } else {
      final err = ref.read(staffProvider).errorMessage ??
          'Không thể xóa tài khoản nhân sự này.';
      ToastHelper.error(context, err, title: 'Thao tác bị từ chối');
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
              label: const Text(
                'Thêm Nhân Viên',
                style: TextStyle(fontWeight: FontWeight.w700),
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
            _StaffSummaryBar(
              totalCount: staffList.length,
              activeCount: staffList.where((u) => !u.isLocked).length,
              lockedCount: staffList.where((u) => u.isLocked).length,
            ),
            const SizedBox(height: 12),
            _buildSearchAndFilters(roles),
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
                title: 'Không thể tải danh sách nhân sự',
                message: staffState.errorMessage!,
                onRetry: () =>
                    ref.read(staffProvider.notifier).loadStaff(force: true),
              )
            else if (filtered.isEmpty)
              _EmptyStaffCard(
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
                _StaffCard(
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

  Widget _buildSearchAndFilters(List<RoleModel> roles) {
    final roleChips = roles
        .where((r) => RbacHelper.normalizeRoleId(r.id) != 'ROLE_USER')
        .toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('staff_search_field'),
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Tìm tên nhân viên, email, mã NV...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.goldDark,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Xóa từ khóa',
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: const Key('staff_role_filter_ALL'),
                    selected: _roleFilter == 'ALL',
                    selectedColor: AppColors.navyDark,
                    backgroundColor: AppColors.backgroundLight,
                    side: BorderSide(
                      color: _roleFilter == 'ALL'
                          ? AppColors.goldPrimary
                          : AppColors.borderColor,
                    ),
                    label: Text(
                      'Tất cả vai trò',
                      style: TextStyle(
                        color: _roleFilter == 'ALL'
                            ? AppColors.goldLight
                            : AppColors.textMain,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onSelected: (_) => setState(() => _roleFilter = 'ALL'),
                  ),
                ),
                for (final role in roleChips)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('staff_role_filter_${role.id}'),
                      selected: _roleFilter == role.id,
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.backgroundLight,
                      side: BorderSide(
                        color: _roleFilter == role.id
                            ? AppColors.parseHexColor(role.badgeColor)
                            : AppColors.borderColor,
                      ),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.parseHexColor(role.badgeColor),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            role.name.isNotEmpty ? role.name : role.id,
                            style: TextStyle(
                              color: _roleFilter == role.id
                                  ? AppColors.goldLight
                                  : AppColors.textMain,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      onSelected: (_) => setState(() => _roleFilter = role.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _statusChips)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('staff_status_filter_${chip.value}'),
                      selected: _statusFilter == chip.value,
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.backgroundLight,
                      side: BorderSide(
                        color: _statusFilter == chip.value
                            ? AppColors.goldPrimary
                            : AppColors.borderColor,
                      ),
                      label: Text(
                        chip.label,
                        style: TextStyle(
                          color: _statusFilter == chip.value
                              ? AppColors.goldLight
                              : AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onSelected: (_) =>
                          setState(() => _statusFilter = chip.value),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffSummaryBar extends StatelessWidget {
  const _StaffSummaryBar({
    required this.totalCount,
    required this.activeCount,
    required this.lockedCount,
  });

  final int totalCount;
  final int activeCount;
  final int lockedCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryPill(
            label: 'Tổng nhân sự',
            value: '$totalCount',
            color: AppColors.navyDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryPill(
            label: 'Hoạt động',
            value: '$activeCount',
            color: AppColors.successDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryPill(
            label: 'Đã khóa',
            value: '$lockedCount',
            color: AppColors.dangerDark,
          ),
        ),
      ],
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.staff,
    required this.role,
    required this.canManageStaff,
    required this.callerIsSysAdmin,
    required this.isBusy,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final UserModel staff;
  final RoleModel role;
  final bool canManageStaff;
  final bool callerIsSysAdmin;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final roleColor = AppColors.parseHexColor(role.badgeColor);
    final displayName = staff.displayName.isNotEmpty ? staff.displayName : 'Nhân sự';
    final avatarChar = AvatarHelper.getAvatarInitial(
      displayName,
      fallback: 'N',
    );
    final isTargetSysAdmin = staff.isSysAdmin;

    return Container(
      key: Key('staff_card_${staff.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: roleColor,
                child: Text(
                  avatarChar,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.navyDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      staff.username.trim().isNotEmpty
                          ? '@${staff.username.trim()}'
                          : DisplayFormatter.friendlyCode(
                              staff.id,
                              prefix: 'NV',
                            ),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: StatusBadge(
                  label: staff.isLocked ? 'Đã khóa' : 'Hoạt động',
                  type: staff.isLocked
                      ? StatusBadgeType.locked
                      : StatusBadgeType.active,
                  compact: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 256),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: roleColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shield_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          role.name.isNotEmpty ? role.name : role.id,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isTargetSysAdmin)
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
                    'Bảo vệ cấp cao',
                    style: TextStyle(
                      color: AppColors.warningDark,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.email_outlined,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  (staff.email ?? '').isNotEmpty ? staff.email! : '---',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.phone_outlined,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  (staff.phone ?? '').isNotEmpty ? staff.phone! : '---',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Đăng nhập cuối: ${(staff.lastLogin ?? '').isNotEmpty ? staff.lastLogin! : 'Chưa đăng nhập'}',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
            ),
          ),
          if (canManageStaff) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.borderColor),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('staff_edit_btn_${staff.id}'),
                    onPressed: (isBusy || (isTargetSysAdmin && !callerIsSysAdmin))
                        ? null
                        : onEdit,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.goldDark,
                      side: const BorderSide(color: AppColors.goldPrimary),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text(
                      'Sửa',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    key: Key('staff_toggle_btn_${staff.id}'),
                    onPressed:
                        (isBusy || isTargetSysAdmin) ? null : onToggleStatus,
                    style: FilledButton.styleFrom(
                      backgroundColor: staff.isLocked
                          ? AppColors.emeraldAction
                          : AppColors.navyAccent,
                      disabledBackgroundColor: AppColors.borderColor,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(
                      staff.isLocked
                          ? Icons.lock_open_rounded
                          : Icons.lock_outline_rounded,
                      size: 16,
                    ),
                    label: Text(
                      staff.isLocked ? 'Mở khóa' : 'Khóa',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  key: Key('staff_delete_btn_${staff.id}'),
                  tooltip: isTargetSysAdmin
                      ? 'Không thể xóa tài khoản SysAdmin'
                      : 'Xóa nhân sự',
                  onPressed: (isBusy || isTargetSysAdmin) ? null : onDelete,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.dangerLight,
                    foregroundColor: AppColors.dangerDark,
                    disabledBackgroundColor: AppColors.borderColor,
                    disabledForegroundColor: AppColors.textMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline_rounded, size: 18),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyStaffCard extends StatelessWidget {
  const _EmptyStaffCard({
    required this.hasFilters,
    required this.onClearFilters,
  });

  final bool hasFilters;
  final VoidCallback onClearFilters;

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
            Icons.badge_outlined,
            size: 42,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            hasFilters
                ? 'Không tìm thấy nhân sự phù hợp'
                : 'Chưa có dữ liệu nhân sự nội bộ',
            style: const TextStyle(
              color: AppColors.navyDark,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? 'Thử xóa từ khóa hoặc chọn lại bộ lọc vai trò.'
                : 'Danh sách tài khoản quản trị và nhân viên sẽ hiển thị tại đây.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
              label: const Text('Xóa bộ lọc'),
            ),
          ],
        ],
      ),
    );
  }
}
