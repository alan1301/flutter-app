import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/rbac/permission_groups.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/language_switcher.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/admin_audit_logs_screen.dart';
import 'package:hotel_mobile_app/features/admin/audit_logs/audit_logs_provider.dart';
import 'package:hotel_mobile_app/features/admin/bookings/admin_bookings_screen.dart';
import 'package:hotel_mobile_app/features/admin/customers/admin_customers_screen.dart';
import 'package:hotel_mobile_app/features/admin/customers/customers_provider.dart';
import 'package:hotel_mobile_app/features/admin/dashboard/admin_dashboard_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/admin_ledger_screen.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/permissions/admin_permissions_screen.dart';
import 'package:hotel_mobile_app/features/admin/permissions/roles_provider.dart';
import 'package:hotel_mobile_app/features/admin/rooms/admin_rooms_screen.dart';
import 'package:hotel_mobile_app/features/admin/saga/admin_saga_monitor_screen.dart';
import 'package:hotel_mobile_app/features/admin/saga/sagas_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/notifications_sheet.dart';
import 'package:hotel_mobile_app/features/admin/shell/widgets/admin_drawer.dart';
import 'package:hotel_mobile_app/features/admin/shell/widgets/admin_shell_controls.dart';
import 'package:hotel_mobile_app/features/admin/staff/admin_staff_screen.dart';
import 'package:hotel_mobile_app/features/admin/staff/staff_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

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
    } else if (tabId == AdminTabIds.customersManagement) {
      final customersState = ref.read(customersProvider);
      if (!customersState.hasLoaded && !customersState.isLoading) {
        unawaited(ref.read(customersProvider.notifier).loadCustomers());
      }
    } else if (tabId == AdminTabIds.auditLogs) {
      final auditState = ref.read(auditLogsProvider);
      if (!auditState.hasLoaded && !auditState.isLoading) {
        unawaited(ref.read(auditLogsProvider.notifier).loadAuditLogs());
      }
    }
  }

  Future<void> _confirmAndLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(context.tr('Xác nhận đăng xuất', 'Confirm sign out')),
        content: Text(
          context.tr(
            'Bạn có chắc muốn đăng xuất khỏi trung tâm quản trị?',
            'Are you sure you want to sign out of the admin console?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(context.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(context.tr('Đăng xuất', 'Sign out')),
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
      context.tr(
        'Đã đăng xuất khỏi khu vực quản trị.',
        'Signed out of the admin console.',
      ),
      title: context.tr('Đã đăng xuất', 'Signed out'),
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
      transactionsProvider.select((s) => s.pendingConfirmationCount),
    );

    final pendingBookingsCount = bookings
        .where(
          (b) =>
              b.status == BookingStatus.pendingCheckIn ||
              b.status == BookingStatus.holding,
        )
        .length;

    final bottomTabs = adminCtx.bottomNavTabs;
    final isEn = context.isEn;
    final activeTabTitle = adminCtx.currentTab?.localizedTitle(isEn: isEn) ??
        context.tr('Quản Trị', 'Admin');

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          key: const Key('admin_drawer_btn'),
          tooltip: context.tr('Mở menu quản trị', 'Open admin menu'),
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
                    context.tr(
                      'Giả lập: ${adminCtx.effectiveStaff?.displayName ?? ''}',
                      'Preview: ${adminCtx.effectiveStaff?.displayName ?? ''}',
                    ),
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
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: LanguageSwitcher(
              variant: LanguageSwitcherVariant.compactPill,
              dense: true,
            ),
          ),
          AdminRealtimeStatusChip(
            key: const Key('admin_realtime_badge'),
            isConnected: notifState.isRealtimeConnected,
          ),
          AdminNotificationBellButton(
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
      drawer: AdminDrawer(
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
          ? AdminBottomNavBar(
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
      return AdminNoTabsAllowedView(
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
      AdminTabIds.customersManagement => const AdminCustomersScreen(),
      AdminTabIds.financialLedger => const AdminLedgerScreen(),
      AdminTabIds.usersManagement => const AdminStaffScreen(),
      AdminTabIds.permissionsConfig => const AdminPermissionsScreen(),
      AdminTabIds.auditLogs => const AdminAuditLogsScreen(),
      AdminTabIds.sagaMonitor => const AdminSagaMonitorScreen(),
      _ => AdminDashboardScreen(onNavigateTab: _onSelectTab),
    };
  }
}
