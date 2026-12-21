import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Builds selectable staff roles, excluding `ROLE_USER` and protecting `ROLE_SYSADMIN`.
List<RoleModel> buildSelectableStaffRoles({
  required List<RoleModel> allRoles,
  required String selectedRoleId,
  required bool callerIsSysAdmin,
  required bool isEditingSysAdmin,
  UserModel? staffToEdit,
}) {
  final filtered = allRoles.where((r) {
    final norm = RbacHelper.normalizeRoleId(r.id);
    if (norm == 'ROLE_USER') return false;
    if (norm == 'ROLE_SYSADMIN' && !callerIsSysAdmin && !isEditingSysAdmin) {
      return false;
    }
    return true;
  }).toList();

  if (!filtered.any(
    (r) => RbacHelper.normalizeRoleId(r.id) == selectedRoleId,
  )) {
    final fallbackName = staffToEdit?.roleName.isNotEmpty == true
        ? staffToEdit!.roleName
        : selectedRoleId;
    filtered.add(
      RoleModel(
        id: selectedRoleId,
        name: fallbackName,
        badgeColor: '#64748b',
      ),
    );
  }

  return filtered;
}

/// Modal sheet drag handle and title header for creating or editing a staff member.
class StaffFormHeader extends StatelessWidget {
  const StaffFormHeader({
    super.key,
    required this.isEditing,
    required this.staffDisplayName,
    required this.isSubmitting,
    required this.onClose,
  });

  final bool isEditing;
  final String? staffDisplayName;
  final bool isSubmitting;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderColor,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.navyDark,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.goldPrimary.withValues(alpha: 0.6),
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                isEditing
                    ? Icons.manage_accounts_rounded
                    : Icons.person_add_alt_1_rounded,
                color: AppColors.goldPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEditing
                        ? 'Chỉnh Sửa Nhân Sự — ${staffDisplayName ?? ''}'
                        : 'Thêm Nhân Sự Mới',
                    style: const TextStyle(
                      color: AppColors.navyDark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    isEditing
                        ? 'Cập nhật hồ sơ & phân gán vai trò'
                        : 'Cấp tài khoản đăng nhập hệ thống quản trị',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Đóng',
              onPressed: isSubmitting ? null : onClose,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

/// Role and account status dropdown selectors for [StaffFormSheet].
class StaffRoleAndStatusFields extends StatelessWidget {
  const StaffRoleAndStatusFields({
    super.key,
    required this.roleOptions,
    required this.effectiveSelectedRole,
    required this.selectedStatus,
    required this.isDisabled,
    required this.isEditingSysAdmin,
    required this.onRoleChanged,
    required this.onStatusChanged,
  });

  final List<RoleModel> roleOptions;
  final String effectiveSelectedRole;
  final String selectedStatus;
  final bool isDisabled;
  final bool isEditingSysAdmin;
  final ValueChanged<String> onRoleChanged;
  final ValueChanged<String> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const Key('staff_form_role_field'),
          initialValue: effectiveSelectedRole,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Phân Gán Vai Trò *',
            prefixIcon: Icon(
              Icons.shield_outlined,
              color: AppColors.goldDark,
            ),
          ),
          items: roleOptions
              .map(
                (r) => DropdownMenuItem<String>(
                  value: RbacHelper.normalizeRoleId(r.id),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.parseHexColor(r.badgeColor),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          r.name.isNotEmpty ? r.name : r.id,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: isDisabled
              ? null
              : (val) {
                  if (val != null) onRoleChanged(val);
                },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: const Key('staff_form_status_field'),
          initialValue: selectedStatus,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Trạng Thái Tài Khoản',
            prefixIcon: Icon(
              Icons.verified_user_outlined,
              color: AppColors.goldDark,
            ),
          ),
          items: const [
            DropdownMenuItem<String>(
              value: 'active',
              child: Text('Đang hoạt động'),
            ),
            DropdownMenuItem<String>(
              value: 'locked',
              child: Text('Tạm khóa'),
            ),
          ],
          onChanged: isDisabled
              ? null
              : (val) {
                  if (val != null) onStatusChanged(val);
                },
        ),
        if (isEditingSysAdmin) ...[
          const SizedBox(height: 8),
          const Text(
            'Tài khoản SysAdmin được bảo vệ: không thể hạ cấp vai trò hoặc tạm khóa.',
            style: TextStyle(
              color: AppColors.warningDark,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
