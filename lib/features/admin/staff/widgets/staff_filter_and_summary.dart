import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/rbac_helper.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/models/role_model.dart';

/// Summary counts bar displaying total, active, and locked staff accounts.
class StaffSummaryBar extends StatelessWidget {
  const StaffSummaryBar({
    super.key,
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
            label: context.tr('Tổng nhân sự', 'Total staff'),
            value: '$totalCount',
            color: AppColors.navyDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryPill(
            label: context.tr('Hoạt động', 'Active'),
            value: '$activeCount',
            color: AppColors.successDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryPill(
            label: context.tr('Đã khóa', 'Locked'),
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

/// Search field, role chips, and status filter bar for the admin staff list.
class StaffFilterBar extends StatelessWidget {
  const StaffFilterBar({
    super.key,
    required this.roles,
    required this.searchController,
    required this.searchQuery,
    required this.roleFilter,
    required this.statusFilter,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onRoleFilterChanged,
    required this.onStatusFilterChanged,
  });

  static const List<({String value, String label})> _statusChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: 'active', label: 'Hoạt động'),
    (value: 'locked', label: 'Đã khóa'),
  ];

  final List<RoleModel> roles;
  final TextEditingController searchController;
  final String searchQuery;
  final String roleFilter;
  final String statusFilter;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onRoleFilterChanged;
  final ValueChanged<String> onStatusFilterChanged;

  @override
  Widget build(BuildContext context) {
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
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: context.tr(
                'Tìm tên nhân viên, email, mã NV...',
                'Search staff name, email, ID...',
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.goldDark,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: context.tr('Xóa từ khóa', 'Clear search'),
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: onClearSearch,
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
                    selected: roleFilter == 'ALL',
                    selectedColor: AppColors.navyDark,
                    backgroundColor: AppColors.backgroundLight,
                    side: BorderSide(
                      color: roleFilter == 'ALL'
                          ? AppColors.goldPrimary
                          : AppColors.borderColor,
                    ),
                    label: Text(
                      context.tr('Tất cả vai trò', 'All roles'),
                      style: TextStyle(
                        color: roleFilter == 'ALL'
                            ? AppColors.goldLight
                            : AppColors.textMain,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onSelected: (_) => onRoleFilterChanged('ALL'),
                  ),
                ),
                for (final role in roleChips)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('staff_role_filter_${role.id}'),
                      selected: roleFilter == role.id,
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.backgroundLight,
                      side: BorderSide(
                        color: roleFilter == role.id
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
                            DomainL10n.roleName(
                              role.name.isNotEmpty ? role.name : role.id,
                              isEn: context.isEn,
                            ),
                            style: TextStyle(
                              color: roleFilter == role.id
                                  ? AppColors.goldLight
                                  : AppColors.textMain,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      onSelected: (_) => onRoleFilterChanged(role.id),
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
                      selected: statusFilter == chip.value,
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.backgroundLight,
                      side: BorderSide(
                        color: statusFilter == chip.value
                            ? AppColors.goldPrimary
                            : AppColors.borderColor,
                      ),
                      label: Text(
                        context.isEn
                            ? DomainL10n.status(chip.label, isEn: true)
                            : chip.label,
                        style: TextStyle(
                          color: statusFilter == chip.value
                              ? AppColors.goldLight
                              : AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onSelected: (_) => onStatusFilterChanged(chip.value),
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
