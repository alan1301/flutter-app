import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Horizontal scrollable selector bar displaying RBAC roles with enabled counts.
class PermissionRoleChipsBar extends StatelessWidget {
  const PermissionRoleChipsBar({
    super.key,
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
                            DomainL10n.roleName(
                              role.name.isNotEmpty ? role.name : role.id,
                              isEn: context.isEn,
                            ),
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

/// Summary banner for the currently selected role with optional custom-role delete button.
class SelectedRoleSummaryCard extends StatelessWidget {
  const SelectedRoleSummaryCard({
    super.key,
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
    final roleLabel = DomainL10n.roleName(
      role.name.isNotEmpty ? role.name : role.id,
      isEn: context.isEn,
    );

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
                    roleLabel,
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
              const Spacer(),
              Text(
                context.tr(
                  '$enabledCount/$totalCount quyền',
                  '$enabledCount/$totalCount permissions',
                ),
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
                  role.description.trim().isNotEmpty && !context.isEn
                      ? role.description
                      : context.tr(
                          'Cấu hình quyền truy cập chi tiết cho vai trò $roleLabel.',
                          'Configure detailed access permissions for $roleLabel.',
                        ),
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
                  tooltip: context.tr(
                    'Xóa vai trò tùy chỉnh',
                    'Delete custom role',
                  ),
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

/// Card grouping related permission switches for the selected role.
class PermissionGroupCard extends StatelessWidget {
  const PermissionGroupCard({
    super.key,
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
