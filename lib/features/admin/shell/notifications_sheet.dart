import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_notifications_provider.dart';
import 'package:hotel_mobile_app/models/notification_model.dart';

/// Filter mode for the notifications BottomSheet tabs.
enum _NotifFilter { all, unread }

/// Opens the luxury Admin Realtime Notification Center BottomSheet.
Future<void> showAdminNotificationsSheet(
  BuildContext context, {
  required void Function(String tabId) onNavigateTab,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.78,
      child: AdminNotificationsSheet(
        onNavigateTab: onNavigateTab,
      ),
    ),
  );
}

/// BottomSheet displaying SSE status (`● Trực tuyến` / `● Đồng bộ 8s`),
/// `Tất cả` / `Chưa đọc` tabs, `Đọc tất cả`, and tap-to-navigate actions.
class AdminNotificationsSheet extends ConsumerStatefulWidget {
  const AdminNotificationsSheet({
    super.key,
    required this.onNavigateTab,
  });

  final void Function(String tabId) onNavigateTab;

  @override
  ConsumerState<AdminNotificationsSheet> createState() =>
      _AdminNotificationsSheetState();
}

class _AdminNotificationsSheetState
    extends ConsumerState<AdminNotificationsSheet> {
  _NotifFilter _filter = _NotifFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminNotificationsProvider);
    final unreadCount = state.unreadCount;
    final visible = _filter == _NotifFilter.unread
        ? state.notifications.where((n) => !n.isRead).toList(growable: false)
        : state.notifications;

    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 42,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.borderColor,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
          child: Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                color: AppColors.goldDark,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr('Thông Báo Realtime', 'Live Notifications'),
                  style: const TextStyle(
                    color: AppColors.navyDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _ConnectionStatusPill(
                isRealtimeConnected: state.isRealtimeConnected,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SheetTabButton(
                          key: const Key('notif_tab_all'),
                          label: context.tr(
                            'Tất cả (${state.notifications.length})',
                            'All (${state.notifications.length})',
                          ),
                          selected: _filter == _NotifFilter.all,
                          onTap: () => setState(() => _filter = _NotifFilter.all),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _SheetTabButton(
                          key: const Key('notif_tab_unread'),
                          label: context.tr(
                            'Chưa đọc ($unreadCount)',
                            'Unread ($unreadCount)',
                          ),
                          selected: _filter == _NotifFilter.unread,
                          onTap: () =>
                              setState(() => _filter = _NotifFilter.unread),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                key: const Key('notif_mark_all_read_btn'),
                onPressed: unreadCount > 0
                    ? () => ref
                        .read(adminNotificationsProvider.notifier)
                        .markAllAsRead()
                    : null,
                child: Text(
                  context.tr('Đọc tất cả', 'Mark all read'),
                  style: TextStyle(
                    color: unreadCount > 0
                        ? AppColors.goldDark
                        : AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Divider(height: 1),
        if (state.isSyncing)
          const LinearProgressIndicator(
            key: Key('notif_loading_indicator'),
            minHeight: 2.5,
            color: AppColors.goldPrimary,
            backgroundColor: AppColors.borderColor,
          ),
        Expanded(
          child: LuxuryRefreshIndicator(
            onRefresh: () =>
                ref.read(adminNotificationsProvider.notifier).manualSync(),
            child: state.isSyncing && state.notifications.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 56),
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.goldPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.tr(
                          'Đang đồng bộ thông báo...',
                          'Syncing notifications...',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : visible.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 48),
                      const Icon(
                        Icons.notifications_off_outlined,
                        size: 42,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _filter == _NotifFilter.unread
                            ? context.tr(
                                'Không có thông báo chưa đọc.',
                                'No unread notifications.',
                              )
                            : context.tr(
                                'Chưa có thông báo mới nào.',
                                'No notifications yet.',
                              ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final notif = visible[index];
                      return _NotificationTile(
                        notification: notif,
                        onTap: () {
                          ref
                              .read(adminNotificationsProvider.notifier)
                              .markAsRead(notif.id);
                          Navigator.of(context).pop();
                          final targetTab = notif.targetTab;
                          if (targetTab != null && targetTab.isNotEmpty) {
                            widget.onNavigateTab(targetTab);
                          }
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _ConnectionStatusPill extends StatelessWidget {
  const _ConnectionStatusPill({required this.isRealtimeConnected});

  final bool isRealtimeConnected;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isRealtimeConnected ? AppColors.successLight : AppColors.warningLight;
    final fgColor =
        isRealtimeConnected ? AppColors.successDark : AppColors.warningDark;
    final label = isRealtimeConnected
        ? context.tr('● Trực tuyến', '● Live')
        : context.tr('● Đồng bộ 8s', '● 8s Sync');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppColors.radiusFull),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fgColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SheetTabButton extends StatelessWidget {
  const _SheetTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.navyDark : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? AppColors.goldLight : AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  final NotificationModel notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPayment = notification.category == 'payment';
    final isRoom = notification.category == 'room';
    final iconBg = isPayment
        ? AppColors.successLight
        : (isRoom ? AppColors.infoLight : AppColors.goldLight);
    final iconFg = isPayment
        ? AppColors.successDark
        : (isRoom ? AppColors.infoDark : AppColors.goldDeep);
    final iconData = _resolveIcon(notification);

    return Material(
      color: notification.isRead
          ? AppColors.surfaceWhite
          : AppColors.goldLight.withValues(alpha: 0.22),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(iconData, color: iconFg, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _localizedTitle(context, notification),
                            style: TextStyle(
                              color: AppColors.navyDark,
                              fontSize: 13.5,
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: const BoxDecoration(
                              color: AppColors.goldDark,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _localizedMessage(context, notification),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _formatNotificationTime(context, notification.timestamp),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _resolveIcon(NotificationModel n) {
    return switch (n.icon) {
      'qrcode' => Icons.qr_code_2_rounded,
      'payments' => Icons.payments_rounded,
      'check_circle' => Icons.check_circle_rounded,
      'meeting_room' => Icons.meeting_room_rounded,
      'calendar_check' => Icons.event_available_rounded,
      _ => n.category == 'payment'
          ? Icons.account_balance_wallet_rounded
          : (n.category == 'room'
              ? Icons.meeting_room_rounded
              : Icons.notifications_rounded),
    };
  }

  String _formatNotificationTime(BuildContext context, DateTime timestamp) {
    final local = timestamp.toLocal();
    final diff = DateTime.now().difference(local);
    if (!diff.isNegative && diff.inSeconds < 60) {
      return context.tr('Vừa xong', 'Just now');
    }
    if (!diff.isNegative && diff.inMinutes < 60) {
      return context.tr(
        '${diff.inMinutes} phút trước',
        '${diff.inMinutes}m ago',
      );
    }
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$hh:$mm $dd/$mo';
  }

  String _localizedTitle(BuildContext context, NotificationModel n) {
    if (!context.isEn) return n.title;
    return switch (n.type) {
      NotificationEventType.bookingCreated => 'New booking',
      NotificationEventType.bookingHeld => 'VietQR hold active',
      NotificationEventType.bookingExpired => 'VietQR hold expired',
      NotificationEventType.sagaCompensated => 'Saga compensation triggered',
      NotificationEventType.transactionCreated =>
        (n.data['status']?.toString() == 'Chờ xác nhận' ||
                n.data['status']?.toString() == 'Chờ xác nhận thanh toán')
            ? 'VietQR transfer awaiting approval'
            : 'New payment transaction',
      NotificationEventType.bookingUpdated => 'Booking status updated',
      NotificationEventType.transactionConfirmed => 'Deposit payment confirmed',
      NotificationEventType.roomUpdated => 'Room status updated',
      NotificationEventType.roomDeleted => 'Room deleted',
      NotificationEventType.bookingDeleted => 'Booking deleted',
      NotificationEventType.rolesUpdated => 'Permissions matrix updated',
      NotificationEventType.staffUpdated => 'Staff member updated',
      NotificationEventType.staffDeleted => 'Staff member removed',
      NotificationEventType.customerUpdated => 'Customer profile updated',
      _ => n.title == 'Thông báo hệ thống' ? 'System notification' : n.title,
    };
  }

  String _localizedMessage(BuildContext context, NotificationModel n) {
    if (!context.isEn || n.data.isEmpty) return n.message;
    final d = n.data;
    final id = d['id']?.toString() ?? '';
    final customerName = d['customerName']?.toString() ??
        d['fullName']?.toString() ??
        'Guest';
    final roomId = d['roomId']?.toString() ?? '';
    final amountRaw = d['amount'] ?? d['totalAmount'];
    final amount = amountRaw is num
        ? amountRaw.toDouble()
        : double.tryParse(amountRaw?.toString() ?? '') ?? 0.0;
    final status = d['status']?.toString() ?? '';
    final method = d['method']?.toString() ?? 'VietQR';

    return switch (n.type) {
      NotificationEventType.bookingCreated =>
        '$customerName booked Room $roomId ($id) • ${CurrencyFormatter.formatVND(amount)}',
      NotificationEventType.bookingHeld =>
        '$customerName is holding Room $roomId ($id) • ${CurrencyFormatter.formatVND(amount)}',
      NotificationEventType.bookingExpired =>
        'Booking $id (Room $roomId - $customerName) expired and the room was reopened.',
      NotificationEventType.sagaCompensated =>
        'Booking ${d['bookingId'] ?? ''} (Room $roomId): ${d['failureReason'] ?? 'Business rule error'}',
      NotificationEventType.transactionCreated =>
        '$customerName • ${CurrencyFormatter.formatVND(amount)} (${DomainL10n.paymentMethod(method, isEn: true)})',
      NotificationEventType.bookingUpdated =>
        'Booking $id (Room $roomId - $customerName) → ${DomainL10n.status(status, isEn: true)}',
      NotificationEventType.transactionConfirmed =>
        'Transaction $id ($customerName • ${CurrencyFormatter.formatVND(amount)}) completed.',
      NotificationEventType.roomUpdated =>
        '${d['name']?.toString().isNotEmpty == true ? 'Room $id (${d['name']})' : 'Room $id'} → ${DomainL10n.status(status, isEn: true)}',
      NotificationEventType.roomDeleted => 'Room $id has been deleted.',
      NotificationEventType.bookingDeleted => 'Booking $id has been deleted.',
      NotificationEventType.rolesUpdated =>
        'Role ${DomainL10n.roleName(d['name']?.toString() ?? id, isEn: true)} permissions were updated.',
      NotificationEventType.staffUpdated =>
        'Staff profile ${d['name'] ?? id} was updated.',
      NotificationEventType.staffDeleted => 'Staff account $id was deleted.',
      NotificationEventType.customerUpdated =>
        'CRM profile for $customerName was updated.',
      _ => n.message,
    };
  }
}
