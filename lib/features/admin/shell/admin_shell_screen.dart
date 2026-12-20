import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/bookings/admin_bookings_screen.dart';
import 'package:hotel_mobile_app/features/admin/data/admin_transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/admin_dashboard_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/admin_ledger_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/admin_permissions_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/rooms/admin_rooms_screen.dart';
import 'package:hotel_mobile_app/features/admin/saga/admin_saga_monitor_screen.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/notifications_sheet.dart';
import 'package:hotel_mobile_app/features/admin/staff/admin_staff_screen.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Main Admin Shell featuring RBAC-filtered BottomNavigationBar, Drawer, Role Simulator,
/// SSE Realtime Bell, and all 6 Admin operational screens.
class AdminShellScreen extends ConsumerStatefulWidget {
  const AdminShellScreen({
    super.key,
    this.initialTabId,
  });

  final String? initialTabId;

  @override
  ConsumerState<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends ConsumerState<AdminShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final AdminNotificationsNotifier _notificationsNotifier;
  String? _pendingInitialTabId;

  @override
  void initState() {
    super.initState();
    _pendingInitialTabId = widget.initialTabId;
    _notificationsNotifier = ref.read(adminNotificationsProvider.notifier);
    Future.microtask(() {
      if (!mounted) return;
      _applyPendingInitialTab();
      _notificationsNotifier.start();
    });
  }

  @override
  void didUpdateWidget(covariant AdminShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTabId != oldWidget.initialTabId &&
        widget.initialTabId != null) {
      _pendingInitialTabId = widget.initialTabId;
      Future.microtask(() {
        if (mounted) _applyPendingInitialTab();
      });
    }
  }

  @override
  void dispose() {
    _notificationsNotifier.stop(updateState: false);
    super.dispose();
  }

  void _applyPendingInitialTab() {
    final target = _pendingInitialTabId;
    if (target == null) return;
    final notifier = ref.read(adminContextProvider.notifier);
    if (notifier.selectTab(target)) {
      _pendingInitialTabId = null;
    } else if (ref.read(adminContextProvider).hasLoadedMeta) {
      _pendingInitialTabId = null;
    }
  }

  void _onSelectTab(String tabId) {
    final changed = ref.read(adminContextProvider.notifier).selectTab(tabId);
    if (!changed) return;

    if (tabId == AdminTabIds.dashboard ||
        tabId == AdminTabIds.roomsManagement ||
        tabId == AdminTabIds.bookingsManagement ||
        tabId == AdminTabIds.financialLedger) {
      unawaited(
        _notificationsNotifier.syncAll(lightSync: true, notifyNew: true),
      );
    } else if (tabId == AdminTabIds.usersManagement) {
      final staffState = ref.read(staffProvider);
      if (!staffState.hasLoaded && !staffState.isLoading) {
        unawaited(ref.read(staffProvider.notifier).loadStaff());
      }
    } else if (tabId == AdminTabIds.permissionsConfig) {
      final rolesState = ref.read(rolesProvider);
      if (!rolesState.hasLoaded && !rolesState.isLoading) {
        unawaited(ref.read(rolesProvider.notifier).loadRoles());
      }
    } else if (tabId == AdminTabIds.sagaMonitor) {
      final sagasState = ref.read(sagasProvider);
      if (!sagasState.hasLoaded && !sagasState.isLoading) {
        unawaited(ref.read(sagasProvider.notifier).loadSagas());
      }
    }
  }

  Future<void> _confirmAndLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xác nhận đăng xuất'),
        content: const Text(
          'Bạn có chắc muốn đăng xuất khỏi trung tâm quản trị?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _notificationsNotifier.stop();
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    ToastHelper.info(
      context,
      'Đã đăng xuất khỏi khu vực quản trị.',
      title: 'Đã đăng xuất',
    );
    context.go(AppRoutes.explore);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AdminToastEvent?>(
      adminNotificationsProvider.select((s) => s.latestToast),
      (previous, next) {
        if (next == null || next.seq == previous?.seq) return;
        ToastHelper.show(
          context,
          title: next.title,
          message: next.message,
          type: next.type,
        );
      },
    );
    ref.listen<AdminContextState>(adminContextProvider, (previous, next) {
      if (_pendingInitialTabId != null &&
          (next.hasLoadedMeta || previous?.rolesConfig != next.rolesConfig)) {
        Future.microtask(() {
          if (mounted) _applyPendingInitialTab();
        });
      }
    });

    final adminCtx = ref.watch(adminContextProvider);
    final notifState = ref.watch(adminNotificationsProvider);
    final bookings = ref.watch(bookingsProvider.select((s) => s.bookings));
    final pendingTxCount = ref.watch(
      adminTransactionsProvider.select((s) => s.pendingConfirmationCount),
    );

    final pendingBookingsCount = bookings
        .where(
          (b) =>
              b.status == BookingStatus.pendingCheckIn ||
              b.status == BookingStatus.holding,
        )
        .length;

    final bottomTabs = adminCtx.bottomNavTabs;
    final activeTabTitle = adminCtx.currentTab?.title ?? 'Quản Trị';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          key: const Key('admin_drawer_btn'),
          tooltip: 'Mở menu quản trị',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                activeTabTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (adminCtx.isSimulatingOtherStaff) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(AppColors.radiusFull),
                  ),
                  child: Text(
                    'Giả lập: ${adminCtx.effectiveStaff?.displayName ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.warningDark,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          _RealtimeStatusChip(
            key: const Key('admin_realtime_badge'),
            isConnected: notifState.isRealtimeConnected,
          ),
          _NotificationBellButton(
            unreadCount: notifState.unreadCount,
            isRealtimeConnected: notifState.isRealtimeConnected,
            onPressed: () => showAdminNotificationsSheet(
              context,
              onNavigateTab: _onSelectTab,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: _AdminDrawer(
        adminCtx: adminCtx,
        pendingBookingsCount: pendingBookingsCount,
        pendingTransactionsCount: pendingTxCount,
        onSelectTab: (tabId) {
          Navigator.of(context).pop();
          _onSelectTab(tabId);
        },
        onSelectSimulatedStaff: (staffId) {
          ref.read(adminContextProvider.notifier).setActiveStaffId(staffId);
        },
        onOpenProfile: () {
          Navigator.of(context).pop();
          context.push(AppRoutes.profile);
        },
        onSwitchCustomer: () {
          Navigator.of(context).pop();
          context.go(AppRoutes.explore);
        },
        onLogout: () {
          Navigator.of(context).pop();
          unawaited(_confirmAndLogout());
        },
      ),
      body: _buildBody(adminCtx: adminCtx),
      bottomNavigationBar: bottomTabs.length >= 2
          ? _AdminBottomNavBar(
              tabs: bottomTabs,
              activeTabId: adminCtx.activeTabId,
              pendingBookingsCount: pendingBookingsCount,
              pendingTransactionsCount: pendingTxCount,
              onSelectTab: _onSelectTab,
            )
          : null,
    );
  }

  Widget _buildBody({
    required AdminContextState adminCtx,
  }) {
    if (adminCtx.allowedTabs.isEmpty) {
      return _NoTabsAllowedView(
        onViewCustomer: () => context.go(AppRoutes.explore),
        onLogout: _confirmAndLogout,
      );
    }

    return switch (adminCtx.activeTabId) {
      AdminTabIds.dashboard => AdminDashboardScreen(
          onNavigateTab: _onSelectTab,
        ),
      AdminTabIds.roomsManagement => const AdminRoomsScreen(),
      AdminTabIds.bookingsManagement => const AdminBookingsScreen(),
      AdminTabIds.financialLedger => const AdminLedgerScreen(),
      AdminTabIds.usersManagement => const AdminStaffScreen(),
      AdminTabIds.permissionsConfig => const AdminPermissionsScreen(),
      AdminTabIds.sagaMonitor => const AdminSagaMonitorScreen(),
      _ => AdminDashboardScreen(onNavigateTab: _onSelectTab),
    };
  }
}

class _RealtimeStatusChip extends StatelessWidget {
  const _RealtimeStatusChip({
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

    return Tooltip(
      message: isConnected
          ? 'Đang đồng bộ thời gian thực qua SSE'
          : 'Mất kết nối SSE — đang tự động kết nối lại',
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
            const SizedBox(width: 6),
            Text(
              isConnected ? 'Realtime' : 'Đang kết nối',
              style: AppTheme.monoStyle(
                fontSize: 11,
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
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
              ? 'Thông báo realtime (Đang kết nối)'
              : 'Thông báo (Đồng bộ 8s)',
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

class _AdminDrawer extends StatelessWidget {
  const _AdminDrawer({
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
    final user = adminCtx.currentUser;
    final activeRoleName = adminCtx.activeRole?.name.isNotEmpty == true
        ? adminCtx.activeRole!.name
        : (user?.roleName.isNotEmpty == true
            ? user!.roleName
            : (user?.normalizedRoleId ?? 'Quản Trị Viên'));
    final displayName = user?.displayName ?? 'Nhân viên';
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
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    alignment: Alignment.center,
                    child: const FaIcon(
                      FontAwesomeIcons.crown,
                      color: AppColors.primary,
                      size: 18,
                    ),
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
                        const Text(
                          'Quản Trị Khách Sạn',
                          style: TextStyle(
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
                      const Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Giả lập nhân sự (SysAdmin)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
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
                            final rName = staff.roleName.isNotEmpty
                                ? staff.roleName
                                : staff.normalizedRoleId;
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
                        tab.label,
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
                    label: const Text(
                      'Xem Trang Khách',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LuxuryButton(
                    key: const Key('admin_logout_btn'),
                    label: 'Đăng xuất',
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

class _AdminBottomNavBar extends StatelessWidget {
  const _AdminBottomNavBar({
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
                        tab.shortLabel,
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

class _NoTabsAllowedView extends StatelessWidget {
  const _NoTabsAllowedView({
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
            const Text(
              'Không có phân hệ quản trị được cấp quyền',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.navyDark,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Vai trò hiện tại không có quyền mở bất kỳ tab quản trị nào.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            LuxuryButton(
              label: 'Xem Trang Khách',
              icon: Icons.storefront_outlined,
              variant: LuxuryButtonVariant.gold,
              onPressed: onViewCustomer,
            ),
            const SizedBox(height: 10),
            LuxuryButton(
              label: 'Đăng xuất',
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
