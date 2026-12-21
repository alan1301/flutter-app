import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/display_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/role_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Card representing an internal staff account with edit, lock/unlock, and delete actions.
class StaffCard extends StatelessWidget {
  const StaffCard({
    super.key,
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
    final isEn = context.isEn;
    final roleColor = AppColors.parseHexColor(role.badgeColor);
    final displayName = staff.displayName.isNotEmpty
        ? staff.displayName
        : context.tr('Nhân sự', 'Staff');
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
                  label: staff.isLocked
                      ? context.tr('Đã khóa', 'Locked')
                      : context.tr('Hoạt động', 'Active'),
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
                          DomainL10n.roleName(
                            role.name.isNotEmpty ? role.name : role.id,
                            isEn: isEn,
                          ),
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
                  child: Text(
                    context.tr('Bảo vệ cấp cao', 'Protected'),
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
            context.tr(
              'Đăng nhập cuối: ${(staff.lastLogin ?? '').isNotEmpty ? staff.lastLogin! : 'Chưa đăng nhập'}',
              'Last login: ${(staff.lastLogin ?? '').isNotEmpty ? staff.lastLogin! : 'Never'}',
            ),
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
                    label: Text(
                      context.tr('Sửa', 'Edit'),
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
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
                      staff.isLocked
                          ? context.tr('Mở khóa', 'Unlock')
                          : context.tr('Khóa', 'Lock'),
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
                      ? context.tr(
                          'Không thể xóa tài khoản SysAdmin',
                          'Cannot delete SysAdmin',
                        )
                      : context.tr('Xóa nhân sự', 'Delete staff'),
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

/// Empty state card shown when no staff records exist or match active filters.
class EmptyStaffCard extends StatelessWidget {
  const EmptyStaffCard({
    super.key,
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
                ? context.tr(
                    'Không tìm thấy nhân sự phù hợp',
                    'No matching staff found',
                  )
                : context.tr(
                    'Chưa có dữ liệu nhân sự nội bộ',
                    'No staff accounts yet',
                  ),
            style: const TextStyle(
              color: AppColors.navyDark,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? context.tr(
                    'Thử xóa từ khóa hoặc chọn lại bộ lọc vai trò.',
                    'Try clearing your search or selecting another role.',
                  )
                : context.tr(
                    'Danh sách tài khoản quản trị và nhân viên sẽ hiển thị tại đây.',
                    'Admin and staff accounts will appear here.',
                  ),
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
              label: Text(context.tr('Xóa bộ lọc', 'Clear filters')),
            ),
          ],
        ],
      ),
    );
  }
}
