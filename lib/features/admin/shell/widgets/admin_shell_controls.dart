import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';

/// Compact indicator chip showing SSE realtime connection status in the app bar.
class AdminRealtimeStatusChip extends StatelessWidget {
  const AdminRealtimeStatusChip({
    super.key,
    required this.isConnected,
  });

  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isConnected ? AppColors.primarySoft : AppColors.statusPendingBg;
    final borderColor =
        isConnected ? AppColors.primaryBorder : AppColors.hairline;
    final dotColor =
        isConnected ? AppColors.primary : AppColors.statusPendingDot;
    final textColor =
        isConnected ? AppColors.primary : AppColors.statusPendingText;

    final isNarrow = MediaQuery.sizeOf(context).width < 410;
    return Tooltip(
      message: isConnected
          ? context.tr(
              'Đang đồng bộ thời gian thực qua SSE',
              'Live syncing over SSE',
            )
          : context.tr(
              'Mất kết nối SSE — đang tự động kết nối lại',
              'SSE disconnected — reconnecting automatically',
            ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: EdgeInsets.symmetric(
          horizontal: isNarrow ? 7 : 10,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppColors.radiusFull),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            if (!isNarrow) ...[
              const SizedBox(width: 6),
              Text(
                isConnected
                    ? context.tr('Realtime', 'Live')
                    : context.tr('Đang kết nối', 'Connecting'),
                style: AppTheme.monoStyle(
                  fontSize: 11,
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// App bar bell icon displaying unread notification count and live SSE dot.
class AdminNotificationBellButton extends StatelessWidget {
  const AdminNotificationBellButton({
    super.key,
    required this.unreadCount,
    required this.isRealtimeConnected,
    required this.onPressed,
  });

  final int unreadCount;
  final bool isRealtimeConnected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final badgeLabel = unreadCount > 99 ? '99+' : '$unreadCount';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          key: const Key('admin_notif_bell_btn'),
          tooltip: isRealtimeConnected
              ? context.tr(
                  'Thông báo realtime (Đang kết nối)',
                  'Live notifications (Connected)',
                )
              : context.tr(
                  'Thông báo (Đồng bộ 8s)',
                  'Notifications (8s polling)',
                ),
          icon: const Icon(Icons.notifications_none_rounded),
          onPressed: onPressed,
        ),
        if (unreadCount > 0)
          Positioned(
            right: 4,
            top: 5,
            child: IgnorePointer(
              child: Container(
                key: const Key('admin_notif_unread_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 16),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AppColors.surface, width: 1.2),
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        if (isRealtimeConnected)
          Positioned(
            right: 8,
            bottom: 8,
            child: IgnorePointer(
              child: Container(
                key: const Key('admin_sse_live_dot'),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// RBAC-filtered bottom navigation bar with pending booking/transaction badges.
class AdminBottomNavBar extends StatelessWidget {
  const AdminBottomNavBar({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.pendingBookingsCount,
    required this.pendingTransactionsCount,
    required this.onSelectTab,
  });

  final List<AdminNavTab> tabs;
  final String activeTabId;
  final int pendingBookingsCount;
  final int pendingTransactionsCount;
  final ValueChanged<String> onSelectTab;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: tabs.map((tab) {
              final selected = tab.id == activeTabId;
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

              return Expanded(
                child: InkWell(
                  key: Key('bottom_nav_${tab.id}'),
                  onTap: () => onSelectTab(tab.id),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            selected ? tab.activeIcon : tab.icon,
                            color: selected
                                ? AppColors.primary
                                : AppColors.onSurfaceSubtle,
                            size: 22,
                          ),
                          if (badgeCount != null)
                            Positioned(
                              right: -10,
                              top: -5,
                              child: Container(
                                key: Key('bottom_badge_${tab.id}'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                constraints: const BoxConstraints(minWidth: 16),
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  badgeCount > 99 ? '99+' : '$badgeCount',
                                  style: TextStyle(
                                    color: badgeTextColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tab.localizedShortLabel(isEn: context.isEn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : AppColors.onSurfaceSubtle,
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
      ),
    );
  }
}

/// Empty state displayed when the active role has access to zero admin modules.
class AdminNoTabsAllowedView extends StatelessWidget {
  const AdminNoTabsAllowedView({
    super.key,
    required this.onViewCustomer,
    required this.onLogout,
  });

  final VoidCallback onViewCustomer;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.admin_panel_settings_outlined,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              context.tr(
                'Không có phân hệ quản trị được cấp quyền',
                'No admin modules assigned',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navyDark,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Vai trò hiện tại không có quyền mở bất kỳ tab quản trị nào.',
                'Your current role does not have permission to access any admin tabs.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            LuxuryButton(
              label: context.tr('Xem Trang Khách', 'Customer View'),
              icon: Icons.storefront_outlined,
              variant: LuxuryButtonVariant.gold,
              onPressed: onViewCustomer,
            ),
            const SizedBox(height: 10),
            LuxuryButton(
              label: context.tr('Đăng xuất', 'Sign out'),
              icon: Icons.logout_rounded,
              variant: LuxuryButtonVariant.danger,
              onPressed: onLogout,
            ),
          ],
        ),
      ),
    );
  }
}
