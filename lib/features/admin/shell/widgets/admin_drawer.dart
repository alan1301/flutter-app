import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/language_switcher.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Slide-out navigation drawer for the admin shell with SysAdmin role simulator.
class AdminDrawer extends StatelessWidget {
  const AdminDrawer({
    super.key,
    required this.adminCtx,
    required this.pendingBookingsCount,
    required this.pendingTransactionsCount,
    required this.onSelectTab,
    required this.onSelectSimulatedStaff,
    required this.onOpenProfile,
    required this.onSwitchCustomer,
    required this.onLogout,
  });

  final AdminContextState adminCtx;
  final int pendingBookingsCount;
  final int pendingTransactionsCount;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onSelectSimulatedStaff;
  final VoidCallback onOpenProfile;
  final VoidCallback onSwitchCustomer;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final user = adminCtx.currentUser;
    final effectiveUser = adminCtx.effectiveStaff ?? user;
    final rawRoleName = adminCtx.activeRole?.name.isNotEmpty == true
        ? adminCtx.activeRole!.name
        : (effectiveUser?.roleName.isNotEmpty == true
            ? effectiveUser!.roleName
            : (effectiveUser?.normalizedRoleId ?? ''));
    final activeRoleName = rawRoleName.isNotEmpty
        ? DomainL10n.roleName(rawRoleName, isEn: isEn)
        : context.tr('Quản Trị Viên', 'Administrator');
    final displayName =
        effectiveUser?.displayName ?? context.tr('Nhân viên', 'Staff');
    final avatarChar = AvatarHelper.getAvatarInitial(
      displayName,
      fallback: 'Q',
    );

    final simulatorChoices = <UserModel>[
      if (adminCtx.staffUsers.isNotEmpty) ...adminCtx.staffUsers,
      if (user != null && !adminCtx.staffUsers.any((s) => s.id == user.id)) user,
    ];

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    alignment: Alignment.center,
                    child: const BrandLogo(width: 28, height: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GRAND HOTEL',
                          style: AppTheme.goldTitleStyle(
                            fontSize: 15,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          context.tr('Quản Trị Khách Sạn', 'Hotel Operations'),
                          style: const TextStyle(
                            color: AppColors.onSurfaceMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: InkWell(
                key: const Key('admin_open_profile_btn'),
                borderRadius: BorderRadius.circular(14),
                onTap: onOpenProfile,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          avatarChar,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              activeRoleName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.onSurfaceSubtle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (adminCtx.canSwitchRoles && simulatorChoices.isNotEmpty) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  key: const Key('admin_role_simulator_box'),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              context.tr(
                                'Giả lập nhân sự (SysAdmin)',
                                'Impersonate staff (SysAdmin)',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          key: const Key('admin_role_simulator_dropdown'),
                          isExpanded: true,
                          dropdownColor: AppColors.surface,
                          iconEnabledColor: AppColors.primary,
                          value: simulatorChoices
                                  .any((s) => s.id == adminCtx.activeStaffId)
                              ? adminCtx.activeStaffId
                              : simulatorChoices.first.id,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                          items: simulatorChoices.map((staff) {
                            final rName = DomainL10n.roleName(
                              staff.roleName.isNotEmpty
                                  ? staff.roleName
                                  : staff.normalizedRoleId,
                              isEn: isEn,
                            );
                            return DropdownMenuItem<String>(
                              value: staff.id,
                              child: Text(
                                '${staff.displayName} ($rName)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(growable: false),
                          onChanged: (nextId) {
                            if (nextId != null) {
                              onSelectSimulatedStaff(nextId);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Divider(color: AppColors.hairline, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              child: Column(
                children: adminCtx.allowedTabs.map((tab) {
                  final isSelected = tab.id == adminCtx.activeTabId;
                  int? badgeCount;
                  Color badgeColor = AppColors.primary;
                  Color badgeTextColor = Colors.white;

                  if (tab.id == AdminTabIds.bookingsManagement &&
                      pendingBookingsCount > 0) {
                    badgeCount = pendingBookingsCount;
                  } else if (tab.id == AdminTabIds.financialLedger &&
                      pendingTransactionsCount > 0) {
                    badgeCount = pendingTransactionsCount;
                    badgeColor = AppColors.danger;
                    badgeTextColor = Colors.white;
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: ListTile(
                      key: Key('drawer_tab_${tab.id}'),
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      selected: isSelected,
                      selectedTileColor: AppColors.primarySoft,
                      leading: Icon(
                        isSelected ? tab.activeIcon : tab.icon,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.onSurfaceSubtle,
                        size: 20,
                      ),
                      title: Text(
                        tab.localizedLabel(isEn: isEn),
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.onSurface,
                          fontSize: 13.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      trailing: badgeCount != null
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '$badgeCount',
                                style: TextStyle(
                                  color: badgeTextColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          : null,
                      onTap: () => onSelectTab(tab.id),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
            const Divider(color: AppColors.hairline, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.language_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr('Ngôn ngữ', 'Language'),
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const LanguageSwitcher(dense: true),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    key: const Key('admin_switch_customer_btn'),
                    onPressed: onSwitchCustomer,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primaryBorder),
                      backgroundColor: AppColors.primarySoft,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.storefront_outlined, size: 18),
                    label: Text(
                      context.tr('Xem Trang Khách', 'Customer View'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LuxuryButton(
                    key: const Key('admin_logout_btn'),
                    label: context.tr('Đăng xuất', 'Sign out'),
                    icon: Icons.logout_rounded,
                    variant: LuxuryButtonVariant.danger,
                    fullWidth: true,
                    onPressed: onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
