import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';

/// Navigation descriptor for an admin module tab.
@immutable
class AdminNavTab {
  const AdminNavTab({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.title,
    required this.icon,
    required this.activeIcon,
    this.inBottomNav = false,
  });

  final String id;
  final String label;
  final String shortLabel;
  final String title;
  final IconData icon;
  final IconData activeIcon;
  final bool inBottomNav;
}

/// Ordered list of all 7 admin module tabs.
const List<AdminNavTab> kAdminNavTabs = [
  AdminNavTab(
    id: AdminTabIds.dashboard,
    label: 'Tổng quan',
    shortLabel: 'Tổng quan',
    title: 'Tổng quan',
    icon: Icons.analytics_outlined,
    activeIcon: Icons.analytics_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.roomsManagement,
    label: 'Quản Lý Phòng',
    shortLabel: 'Phòng',
    title: 'Quản Lý Phòng',
    icon: Icons.meeting_room_outlined,
    activeIcon: Icons.meeting_room_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.bookingsManagement,
    label: 'Quản Lý Đặt Phòng & CCCD',
    shortLabel: 'Đơn đặt',
    title: 'Quản Lý Đặt Phòng',
    icon: Icons.book_online_outlined,
    activeIcon: Icons.book_online_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.sagaMonitor,
    label: 'Giám Sát Saga',
    shortLabel: 'Saga',
    title: 'Giám Sát Saga & Giao Dịch Phân Tán',
    icon: Icons.account_tree_outlined,
    activeIcon: Icons.account_tree_rounded,
    inBottomNav: false,
  ),
  AdminNavTab(
    id: AdminTabIds.financialLedger,
    label: 'Sổ Quỹ & Thu Chi',
    shortLabel: 'Sổ quỹ',
    title: 'Sổ Quỹ & Thu Chi',
    icon: Icons.account_balance_wallet_outlined,
    activeIcon: Icons.account_balance_wallet_rounded,
    inBottomNav: true,
  ),
  AdminNavTab(
    id: AdminTabIds.usersManagement,
    label: 'Quản Trị Viên & Nhân Sự',
    shortLabel: 'Nhân sự',
    title: 'Quản Trị Viên & Nhân Sự',
    icon: Icons.badge_outlined,
    activeIcon: Icons.badge_rounded,
    inBottomNav: false,
  ),
  AdminNavTab(
    id: AdminTabIds.permissionsConfig,
    label: 'Cấu Hình Phân Quyền',
    shortLabel: 'Phân quyền',
    title: 'Cấu Hình Phân Quyền',
    icon: Icons.admin_panel_settings_outlined,
    activeIcon: Icons.admin_panel_settings_rounded,
    inBottomNav: false,
  ),
];
